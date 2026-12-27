#!/bin/sh
set -eu

cd "${GITHUB_WORKSPACE:-/github/workspace}"

npm ci --ignore-scripts
result=$(HOMEY_HEADLESS=1 HOMEY_PAT="$1" homey app publish --json) || {
  status=$?
  printf '%s\n' "$result" >&2
  exit "$status"
}

outputs=$(printf '%s\n' "$result" | jq -ers '
  select(length == 1) | .[0]
  | select(.id | strings | test("\\A[a-zA-Z0-9._-]+\\z"))
  | "https://tools.developer.homey.app/apps/app/\(.id)" as $app
  | select(.url | strings | startswith($app + "/build/") and (test("[\\r\\n]") | not))
  | "url=\($app)", "build_url=\(.url)"
') || {
  echo "Expected an app ID and build URL from homey app publish --json" >&2
  exit 1
}

printf '%s\n' "$outputs" >> "$GITHUB_OUTPUT"
