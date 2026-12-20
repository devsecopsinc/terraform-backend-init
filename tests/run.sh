#!/usr/bin/env bash
# Run tests/test.sh in a container against the AWS Emulator
set -euo pipefail
cd "$(dirname "$0")/.."
docker build -q -t terraform-backend-init-test tests >/dev/null
docker run --rm --memory=2g -v "$PWD:/src:ro" terraform-backend-init-test /src/tests/test.sh
