#!/bin/bash
set -euo pipefail

version=$1
config=$2
src=$3

if [ "$config" = default ]; then
  configure_flags=()
elif [ "$config" = opt ]; then
  configure_flags=(--enable-optimizations)
elif [ "$config" = jit ]; then
  configure_flags=(--enable-experimental-jit)
else
  echo "unknown build config: $config" >&2
  exit 1
fi

build=/tmp/build-$version-$config
mkdir "$build"
cd "$build"

"$src/configure" --prefix="/opt/cpython/$version-$config" "${configure_flags[@]}"
make -j"$(nproc)"
make install
mkdir -p /opt/bin
ln -s "/opt/cpython/$version-$config/bin/python3" "/opt/bin/cpython-$version-$config"

make distclean
