#!/usr/bin/env bash
set -euo pipefail

# Print the environment a GitHub Actions run deploys to, nothing when it deploys nowhere.
# A manual run (MANUAL_ENV) goes to the environment it names.
# Pull requests to main and pushes to main go to DEV_ENV.
# Release tags (v1.2.3, v1.2.3-hotfix1) go to PROD_ENV.
# A release without changes in WORKING_DIRECTORY since the previous one goes nowhere.

# Logging helpers
_date=$(command -v gdate || command -v date)
log()   { printf '[%s] [INFO] %s\n' "$($_date '+%Y-%m-%d %H:%M:%S.%3N')" "$*" >&2; }

release_regex='^v[0-9]+\.[0-9]+\.[0-9]+(-hotfix[0-9]+)?$'

if [[ -n "${MANUAL_ENV:-}" ]]; then
  echo "$MANUAL_ENV"
elif [[ "$GITHUB_EVENT_NAME" == "pull_request" ]]; then
  if [[ "$GITHUB_BASE_REF" == "main" ]]; then
    echo "$DEV_ENV"
  fi
elif [[ "$GITHUB_REF_TYPE" == "branch" ]]; then
  if [[ "$GITHUB_REF_NAME" == "main" ]]; then
    echo "$DEV_ENV"
  fi
elif [[ "$GITHUB_REF_NAME" =~ $release_regex ]]; then
  # Path filters do not apply to tags, compare with the previous release instead
  if previous=$(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' "$GITHUB_SHA^" 2>/dev/null) \
    && git diff --quiet "$previous" "$GITHUB_SHA" -- "$WORKING_DIRECTORY"; then
    log "release: no changes in '$WORKING_DIRECTORY' since '$previous', skipping."
  else
    echo "$PROD_ENV"
  fi
fi
