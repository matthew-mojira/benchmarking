#!/bin/bash
set -euo pipefail

# Builds every target in docker-bake.hcl, or only the targets named as arguments.
docker buildx bake "$@" < /dev/null
