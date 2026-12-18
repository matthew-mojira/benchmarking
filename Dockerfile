# syntax=docker/dockerfile:1
FROM gcc:16-trixie AS base

WORKDIR /build

# Install LLVM
ARG LLVM_VERSION
RUN if [ -n "$LLVM_VERSION" ]; then \
      mkdir -p /etc/apt/keyrings \
   && curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key -o /etc/apt/keyrings/llvm.asc \
   && echo "deb [signed-by=/etc/apt/keyrings/llvm.asc] https://apt.llvm.org/trixie/ llvm-toolchain-trixie-$LLVM_VERSION main" > /etc/apt/sources.list.d/llvm.list \
   && apt-get update \
   && apt-get install -y --no-install-recommends "clang-$LLVM_VERSION" "llvm-$LLVM_VERSION"; \
    fi

# Installs wasmtime and the WASI SDK of version WASI_SDK_VERSION.
FROM base AS wasi
ARG WASMTIME_VERSION
RUN curl -fsSL "https://github.com/bytecodealliance/wasmtime/releases/download/v$WASMTIME_VERSION/wasmtime-v$WASMTIME_VERSION-x86_64-linux.tar.xz" \
  | tar -xJ -C /opt \
 && ln -s "/opt/wasmtime-v$WASMTIME_VERSION-x86_64-linux/wasmtime" /usr/local/bin/wasmtime
ARG WASI_SDK_VERSION
RUN curl -fsSL "https://github.com/WebAssembly/wasi-sdk/releases/download/wasi-sdk-$WASI_SDK_VERSION/wasi-sdk-$WASI_SDK_VERSION.0-x86_64-linux.tar.gz" \
  | tar -xz -C /opt \
 && ln -s "/opt/wasi-sdk-$WASI_SDK_VERSION.0-x86_64-linux" /opt/wasi-sdk

# Wasm engines

# Installs the newest wasmtime build of the main branch.
FROM base AS engine-wasmtime
ADD https://github.com/bytecodealliance/wasmtime/releases/download/dev/wasmtime-dev-x86_64-linux.tar.xz /tmp/
RUN mkdir -p /opt/engines/wasmtime /opt/engines/bin \
 && tar -xJf /tmp/wasmtime-dev-x86_64-linux.tar.xz -C /opt/engines/wasmtime --strip-components=1 \
 && ln -s /opt/engines/wasmtime/wasmtime /opt/engines/bin/wasmtime

# Builds Virgil and then Wizard from the newest commits of their default branches.
FROM base AS engine-wizard
ADD --keep-git-dir=true https://github.com/titzer/virgil.git /build/virgil
ADD --keep-git-dir=true https://github.com/titzer/wizard-engine.git /opt/engines/wizard-engine
ENV PATH=$PATH:/build/virgil/bin
RUN make -C /build/virgil
RUN git -C /opt/engines/wizard-engine fetch --unshallow \
 && make -C /opt/engines/wizard-engine -j \
 && mkdir -p /opt/engines/bin \
 && ln -s /opt/engines/wizard-engine/bin/wizeng.x86-64-linux /opt/engines/bin/wizeng

# Collects every engine under /opt/engines, with a link to each in /opt/engines/bin.
FROM scratch AS wasm-engines
COPY --from=engine-wasmtime /opt/engines /opt/engines
COPY --from=engine-wizard /opt/engines /opt/engines

# cpython

FROM scratch AS cpython-src
ARG COMMIT
ADD --keep-git-dir=true https://github.com/python/cpython.git#${COMMIT} /

FROM base AS cpython-linux
COPY build/cpython.sh build/
ARG VERSION
ARG CONFIG
RUN --mount=type=bind,from=cpython-src,target=/src/cpython,rw \
    bash build/cpython.sh "$VERSION" "$CONFIG" /src/cpython

FROM wasi AS cpython-wasi
COPY build/cpython-wasi.sh build/
ARG VERSION
ARG CONFIG
COPY --from=cpython-src / /opt/cpython/$VERSION-$CONFIG/
RUN bash build/cpython-wasi.sh "$VERSION" "$CONFIG" "/opt/cpython/$VERSION-$CONFIG"
COPY --from=wasm-engines / /

# pypy

FROM scratch AS pypy-src
ARG COMMIT
ADD --keep-git-dir=true https://github.com/pypy/pypy.git#${COMMIT} /

# Installs the packages PyPy's build needs and the prebuilt PyPy2.7 that
# translates PyPy.
FROM base AS pypy-linux
RUN apt-get update \
 && apt-get install -y --no-install-recommends gcc make libffi-dev pkg-config zlib1g-dev libbz2-dev \
      libsqlite3-dev libncurses-dev libexpat1-dev libssl-dev libgdbm-dev tk-dev libgc-dev liblzma-dev
ARG PYPY2_VERSION
RUN curl -fsSL "https://downloads.python.org/pypy/pypy2.7-v$PYPY2_VERSION-linux64.tar.gz" \
  | tar -xz -C /opt \
 && ln -s "/opt/pypy2.7-v$PYPY2_VERSION-linux64/bin/pypy2.7" /usr/local/bin/pypy2.7
COPY build/pypy.sh build/
ARG VERSION
ARG CONFIG
RUN --mount=type=bind,from=pypy-src,target=/src/pypy,rw \
    bash build/pypy.sh "$VERSION" "$CONFIG" /src/pypy
