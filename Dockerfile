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
