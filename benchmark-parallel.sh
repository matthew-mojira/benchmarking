#!/bin/bash
set -uo pipefail

JOBS=6

BUILDS=(
  #3.10.22-default
  3.10.22-opt
  3.11.18-default
  3.11.18-opt
  3.12.16-default
  3.12.16-opt
  3.13.18-default
  3.13.18-opt
  3.13.18-jit
  3.14.10-default
  3.14.10-opt
  3.14.10-jit
  3.15.2-default
  3.15.2-opt
  3.15.2-jit
)

mkdir -p results

parallel --will-cite -j "$JOBS" \
  'docker run --rm --cpuset-cpus $(( ({%}-1)*2 ))-$(( ({%}-1)*2+1 )) -v "$PWD/results:/results" python/cpython:{} /opt/pyperformance/bin/pyperformance run -f --python=/opt/bin/cpython-{} -o /results/cpython-{}.json > results/cpython-{}.log 2>&1 < /dev/null' \
  ::: "${BUILDS[@]}"
