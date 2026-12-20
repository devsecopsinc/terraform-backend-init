#!/usr/bin/env bash
# Install and start the AWS Emulator on a GitHub runner, and point later steps at it
set -euo pipefail
version=$(sed -n 's/^ARG EMULATOR_VERSION=//p' "$(dirname "$0")/Dockerfile")
curl -fsSL -o "$RUNNER_TEMP/emulator.deb" \
  "https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/aws-emulator_$version-1_$(dpkg --print-architecture).deb"
sudo dpkg -i "$RUNNER_TEMP/emulator.deb"
nohup aws-emulator --telemetry off >"$RUNNER_TEMP/emulator.log" 2>&1 &

home="$HOME/.aws/emulator/9297"
cat >>"$GITHUB_ENV" <<ENV
AWS_ENDPOINT_URL=https://127.0.0.1:9297
AWS_CA_BUNDLE=$home/ca.pem
AWS_SHARED_CREDENTIALS_FILE=$home/emulator_credentials
AWS_EC2_METADATA_DISABLED=true
AWS_REGION=us-east-1
ENV
timeout 60 bash -c "until [[ -f $home/ca.pem ]] && curl -fs --cacert $home/ca.pem https://127.0.0.1:9297/__admin/health; do sleep 1; done" \
  || { cat "$RUNNER_TEMP/emulator.log"; exit 1; }
