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

export RESULT='{"id":"com.test.app","url":"https://tools.developer.homey.app/apps/app/com.test.app/build/42"}'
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
missing_url='{"id":"com.test.app"}'
multiline='{"id":"com.test.app","url":"https://tools.developer.homey.app/apps/app/com.test.app/build/42\nextra=value"}'
for RESULT in '' '{}' 'invalid' "$missing_url" "$multiline" "$RESULT $RESULT"; do
  if run_action 2>/dev/null; then
    echo "Expected invalid output to fail" >&2
    exit 1
  fi
  test ! -s "$GITHUB_OUTPUT"
done
