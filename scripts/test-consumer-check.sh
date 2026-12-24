#!/usr/bin/env bash
# Exercises tools/consumer-check/run.sh --resolve against a fake curl: a version Central lists is
# printed, and a refused request or a listing with no version fails instead of printing nothing.
set -euo pipefail

run="$(cd "$(dirname "$0")/.." && pwd)/tools/consumer-check/run.sh"
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
failures=0

cat > "$dir/curl" <<'FAKE'
#!/usr/bin/env bash
if [ -z "${FAKE_XML:-}" ]; then
  echo "curl: (22) The requested URL returned error: 429" >&2
  exit 22
fi
printf '%s\n' "$FAKE_XML"
FAKE
chmod +x "$dir/curl"

expect() { # expect NAME ok|fail OUTPUT XML
  local got=ok output
  output="$(FAKE_XML="$4" PATH="$dir:$PATH" bash "$run" --published latest --resolve 2> /dev/null)" ||
    got=fail
  if [ "$got" != "$2" ] || [ "$output" != "$3" ]; then
    echo "FAIL: $1 gave $got '$output', want $2 '$3'"
    failures=$((failures + 1))
  fi
}

expect "release version" ok 1.2.3 '<metadata><release>1.2.3</release></metadata>'
expect "rate limited" fail '' ''
expect "no version listed" fail '' '<metadata/>'

if [ "$failures" -ne 0 ]; then
  exit 1
fi
echo "test-consumer-check: 3 cases passed"
