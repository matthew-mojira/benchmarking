#!/bin/bash
set -euo pipefail

version=$1
config=$2
src=$3

if [ "$config" = jit ]; then
  opt=jit
elif [ "$config" = o2 ]; then
  opt=2
else
  echo "unknown build config: $config" >&2
  exit 1
fi

export PYPY_USESSION_DIR=/tmp/pypy-usession
export PYPY_ARCHIVES_DIR=/tmp/pypy-archives
builddir=/tmp/pypy-package
mkdir -p "$PYPY_USESSION_DIR" "$builddir"

cd "$src/pypy/goal"
pypy2.7 ../../rpython/bin/rpython --opt="$opt"

# Packages the translated interpreter with itself, installing pip first when
# package.py uses it.
cd "$src"
pypy_c=$(echo pypy/goal/pypy3.*-c)
if grep -q '"pip", "install"' pypy/tool/release/package.py; then
  "./$pypy_c" -m ensurepip
fi
name=pypy$version-linux64
"./$pypy_c" pypy/tool/release/package.py --archive-name="$name" --builddir="$builddir"

mkdir -p /opt/pypy /opt/bin
mv "$builddir/$name" "/opt/pypy/$version-$config"
ln -s "/opt/pypy/$version-$config/bin/pypy3" "/opt/bin/pypy-$version-$config"

# Compiles the standard library to bytecode at optimization levels 0, 1 and 2.
"/opt/pypy/$version-$config/bin/pypy3" -Wi -m compileall -q -o 0 -o 1 -o 2 -j0 -f \
  -x 'bad_coding|badsyntax|site-packages|test/test_lib2to3/data' \
  "/opt/pypy/$version-$config/lib" || true

rm -rf "$PYPY_USESSION_DIR" "$PYPY_ARCHIVES_DIR" "$builddir"
