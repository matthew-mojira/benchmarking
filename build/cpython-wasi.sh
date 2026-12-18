#!/bin/bash
set -euo pipefail

version=$1
config=$2
src=$3

if [ "$config" != default ]; then
  echo "build config $config is not supported on WASI" >&2
  exit 1
fi

cd "$src"

# Builds python.wasm and its runner script in the source tree with the WASI
# build tool of this version.
if [ -d Platforms/WASI ]; then
  python3 Platforms/WASI build
elif [ -d Tools/wasm/wasi ]; then
  python3 Tools/wasm/wasi build
elif [ -f Tools/wasm/wasi.py ]; then
  python3 Tools/wasm/wasi.py build
else
  echo "no WASI build tooling in the source tree of $version" >&2
  exit 1
fi

# Links the runner script the build generates as the interpreter.
mkdir -p /opt/bin
ln -s "$src/cross-build/wasm32-wasip1/python.sh" "/opt/bin/cpython-$version-$config"
