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
  def identifier: type == "string" and test("\\A[a-zA-Z0-9._-]+\\z");
  select(length == 1) | .[0]
  | select(.id | identifier)
  | select(.buildId | type == "number" or identifier)
  | "https://tools.developer.homey.app/apps/app/\(.id)" as $app
  | select(.url == "\($app)/build/\(.buildId)")
  | "url=\($app)", "build_url=\(.url)"
') || {
  echo "Unexpected publish result. Check Homey Developer Tools before retrying the upload." >&2
  exit 1
}

printf '%s\n' "$outputs" >> "$GITHUB_OUTPUT"
