#!/usr/bin/env bash
# Run every pre-commit hook in a container
set -euo pipefail
cd "$(dirname "$0")"
docker run --rm -e "USERID=$(id -u):$(id -g)" -v "$PWD:/lint" -w /lint \
  ghcr.io/antonbabenko/pre-commit-terraform:v1.110.0@sha256:53b6bdf0fee181281c38a34a049e4fd1040aace981e2adffca78de32958290ed run --all-files
