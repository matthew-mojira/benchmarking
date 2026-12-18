# Pinned source commit for each implementation and version.
variable "COMMITS" {
  default = {
    "cpython-3.10.22" = "acb4dc12b6df8615af7b43120ef601e04072f7d2"
    "cpython-3.11.18" = "26badd80b6dc7786cd8fb63c3608a31f04754219"
    "cpython-3.12.16" = "2c2462afc5d978d31f3d073001fc202d269917ff"
    "cpython-3.13.18" = "0d4bd512fc429e3d4eacdd113c975e161f21644d"
    "cpython-3.14.11" = "28de0e370c679378fe11ef1de8aecc6df1329e99"
    "cpython-3.15.3"  = "3c3c05ec04b647b404a16fc93ec6ab8bd2e1e2d3"
    "pypy-3.10-v7.3.19" = "64367dfeb2639a9eabdcf1659f804efc47a783ce"
    "pypy-3.11-v8.0.1"  = "ec82f20141cf9ea824c824ddd066b7e210aa97fb"
    "pypy-3.12-v8.1.1"  = "332f95ac5277e19b8e1bab12314926adcdf599eb"
  }
}

# LLVM major version for each build that needs one.
variable "LLVM" {
  default = {
    "cpython-x86_64-linux-3.13.18-jit" = "18"
    "cpython-x86_64-linux-3.14.11-jit" = "19"
    "cpython-x86_64-linux-3.15.3-jit"  = "21"
  }
}

# WASI SDK major version for each build that needs one.
variable "WASI_SDK" {
  default = {
    "cpython-wasm32-wasi-3.13.18" = "24"
    "cpython-wasm32-wasi-3.14.11" = "24"
    "cpython-wasm32-wasi-3.15.3"  = "33"
  }
}

# wasmtime version that builds and runs the WASI images.
variable "WASMTIME" {
  default = "47.0.2"
}

# PyPy2.7 version that translates PyPy.
variable "PYPY2" {
  default = "8.1.1"
}

# Docker platform the image runs on for each target.
variable "PLATFORMS" {
  default = {
    "x86_64-linux" = "linux/amd64"
    "wasm32-wasi"  = "linux/amd64"
  }
}

group "default" {
  targets = ["bench"]
}

# Builds one image per matrix entry with the Dockerfile stage <impl>-<os>, where
# <os> is the part of the target after the architecture.
target "bench" {
  name = "${b.lang}-${b.impl}-${b.target}-${replace(b.version, ".", "_")}-${b.config}"
  matrix = {
    b = [
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.10.22", config = "default" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.10.22", config = "opt" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.11.18", config = "default" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.11.18", config = "opt" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.12.16", config = "default" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.12.16", config = "opt" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.13.18", config = "default" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.13.18", config = "opt" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.13.18", config = "jit" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.14.11", config = "default" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.14.11", config = "opt" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.14.11", config = "jit" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.15.3",  config = "default" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.15.3",  config = "opt" },
      { lang = "python", impl = "cpython", target = "x86_64-linux", version = "3.15.3",  config = "jit" },
      { lang = "python", impl = "cpython", target = "wasm32-wasi",  version = "3.13.18", config = "default" },
      { lang = "python", impl = "cpython", target = "wasm32-wasi",  version = "3.14.11", config = "default" },
      { lang = "python", impl = "cpython", target = "wasm32-wasi",  version = "3.15.3",  config = "default" },
      { lang = "python", impl = "pypy",    target = "x86_64-linux", version = "3.10-v7.3.19", config = "jit" },
      { lang = "python", impl = "pypy",    target = "x86_64-linux", version = "3.10-v7.3.19", config = "o2" },
      { lang = "python", impl = "pypy",    target = "x86_64-linux", version = "3.11-v8.0.1",  config = "jit" },
      { lang = "python", impl = "pypy",    target = "x86_64-linux", version = "3.11-v8.0.1",  config = "o2" },
      { lang = "python", impl = "pypy",    target = "x86_64-linux", version = "3.12-v8.1.1",  config = "jit" },
      { lang = "python", impl = "pypy",    target = "x86_64-linux", version = "3.12-v8.1.1",  config = "o2" },
    ]
  }
  context    = "."
  dockerfile = "Dockerfile"
  target     = "${b.impl}-${split("-", b.target)[1]}"
  platforms  = [PLATFORMS[b.target]]
  args = {
    VERSION          = b.version
    COMMIT           = COMMITS["${b.impl}-${b.version}"]
    CONFIG           = b.config
    LLVM_VERSION     = lookup(LLVM, "${b.impl}-${b.target}-${b.version}-${b.config}", "")
    WASI_SDK_VERSION = lookup(WASI_SDK, "${b.impl}-${b.target}-${b.version}", "")
    WASMTIME_VERSION = WASMTIME
    PYPY2_VERSION    = PYPY2
  }
  tags   = ["bench/${b.lang}/${b.impl}-${b.target}:${b.version}-${b.config}"]
  labels = { benchmarking = "true" }
  output = ["type=docker"]
}
