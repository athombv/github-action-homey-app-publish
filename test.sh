#!/bin/sh
set -eu

cd "$(dirname "$0")"
workspace=$(mktemp -d)
trap 'rm -rf "$workspace"' EXIT
export GITHUB_WORKSPACE="$workspace" GITHUB_OUTPUT="$workspace/output"
export PATH="$workspace:$PATH"

cat > "$workspace/homey" <<'STUB'
#!/bin/sh
set -eu
test "$*" = "app publish --json"
test "$HOMEY_HEADLESS" = 1
test "$HOMEY_PAT" = fixture
printf '%s\n' "$RESULT"
exit "${EXIT_CODE:-0}"
STUB
chmod +x "$workspace/homey"

printf '%s\n' '#!/bin/sh' 'test "$*" = "ci --ignore-scripts"' > "$workspace/npm"
chmod +x "$workspace/npm"

run_action() {
  sh entrypoint.sh fixture
}

export RESULT='{"id":"com.test.app","buildId":42,"url":"https://tools.developer.homey.app/apps/app/com.test.app/build/42"}'
expected='url=https://tools.developer.homey.app/apps/app/com.test.app
build_url=https://tools.developer.homey.app/apps/app/com.test.app/build/42'

run_action
test "$(cat "$GITHUB_OUTPUT")" = "$expected"

echo '{"id":"stale","version":"1.0.0"}' > "$workspace/app.json"
: > "$GITHUB_OUTPUT"
run_action
test "$(cat "$GITHUB_OUTPUT")" = "$expected"

: > "$GITHUB_OUTPUT"
export EXIT_CODE=42
status=0
run_action 2>/dev/null || status=$?
test "$status" = 42
test ! -s "$GITHUB_OUTPUT"

unset EXIT_CODE
valid=$RESULT

expect_invalid_result() {
  RESULT=$1
  if run_action 2>/dev/null; then
    echo "Expected invalid output to fail: $RESULT" >&2
    exit 1
  fi
  test ! -s "$GITHUB_OUTPUT"
}

expect_invalid_result ''
expect_invalid_result '{}'
expect_invalid_result 'invalid'
expect_invalid_result "$valid $valid"

for change in 'del(.buildId) | .url |= sub("42$"; "undefined")' \
  '.buildId = null | .url |= sub("42$"; "null")' '.buildId = ""' \
  '.buildId = 43' 'del(.url)' '.url += "\nextra=value"' '.id = "other"'; do
  invalid=$(printf '%s\n' "$valid" | jq -c "$change")
  expect_invalid_result "$invalid"
done
