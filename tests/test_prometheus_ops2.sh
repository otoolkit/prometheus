#!/usr/bin/env bash
# prometheus 0.3.0 测试：promtool check / snapshot / audit（mock）。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"

ENTRY="$TEST_ROOT/bin/prometheustoolbox"
WORK=$(tmpdir)
export HOME="$WORK/home"
mkdir -p "$HOME" "$WORK/bin"
export PRTB_LOG_DIR="$WORK/logs"
export FAKE_LOG="$WORK/curl.log"
: >"$FAKE_LOG"

cat >"$WORK/bin/fake-curl" <<'SH'
#!/usr/bin/env bash
printf 'ARGS:%s\n' "$*" >>"$FAKE_LOG"
url=""
method="GET"
prev=""
for a in "$@"; do
  [ "$prev" = "-X" ] && method="$a"
  case "$a" in http://*|https://*) url="$a" ;; esac
  prev="$a"
done
case "$url" in
  */api/v1/rules*) printf '%s\n' '{"status":"success","data":{"groups":[{"name":"node.rules","file":"node.yml","rules":[{"name":"HighCPU","state":"firing","health":"ok","labels":{},"alerts":[{"state":"firing"},{"state":"pending"}]},{"name":"BadRule","state":"inactive","health":"err","labels":{"severity":"critical"},"alerts":[]}]}]}}' ;;
  */api/v1/admin/tsdb/snapshot)
    printf 'METHOD:%s\n' "$method" >>"$FAKE_LOG"
    printf '%s\n' '{"status":"success","data":{"name":"20261223T171500Z-abc"}}'
    ;;
  *) printf '{"status":"error"}\n'; exit 22 ;;
esac
SH
cat >"$WORK/bin/promtool" <<'SH'
#!/usr/bin/env bash
printf 'PROMTOOL:%s\n' "$*" >>"$FAKE_LOG"
file=""
for a in "$@"; do case "$a" in *.yml) file="$a" ;; esac; done
if [ -n "$file" ] && grep -q INVALID "$file" 2>/dev/null; then
  printf 'FAILED: parse error in %s\n' "$file" >&2
  exit 1
fi
printf 'SUCCESS: %s is valid\n' "$file"
SH
chmod +x "$WORK/bin/fake-curl" "$WORK/bin/promtool"
export PRTB_CLIENT="$WORK/bin/fake-curl"
export PATH="$WORK/bin:$PATH"
TOKEN="$WORK/token"
printf 'fake-prom-token\n' >"$TOKEN"
chmod 600 "$TOKEN"

printf 'global:\n  scrape_interval: 15s\n' >"$WORK/config.yml"
printf 'groups: []\n' >"$WORK/rules.yml"
printf 'INVALID\n' >"$WORK/bad.yml"

assert_exit_code 0 "$ENTRY" instance add demo --url http://127.0.0.1:9090 --credential-file "$TOKEN"
assert_exit_code 0 "$ENTRY" instance use demo

out=$("$ENTRY" check "$WORK/config.yml" --json 2>/dev/null)
assert_contains "$out" '"valid":true' "check config valid"
out=$("$ENTRY" check "$WORK/rules.yml" --rules --json 2>/dev/null)
assert_contains "$out" '"type":"rules"' "check rules type"
assert_contains "$out" '"valid":true' "check rules valid"
rc=0
out=$("$ENTRY" check "$WORK/bad.yml" --json 2>/dev/null) || rc=$?
assert_eq 1 "$rc" "check invalid exit 1"
assert_contains "$out" '"valid":false' "check invalid json"

out=$("$ENTRY" snapshot --json 2>/dev/null)
assert_contains "$out" '"applied":false' "snapshot dry-run"
assert_not_contains "$(cat "$FAKE_LOG")" "METHOD:POST" "dry-run does not POST"
assert_exit_code 3 "$ENTRY" snapshot --apply
out=$("$ENTRY" snapshot --apply --yes --json 2>/dev/null)
assert_contains "$out" '"applied":true' "snapshot applied"
assert_contains "$out" '"snapshot":"20261223T171500Z-abc"' "snapshot name"
assert_contains "$(cat "$FAKE_LOG")" "METHOD:POST" "snapshot POST"

out=$("$ENTRY" audit --json 2>/dev/null)
assert_contains "$out" '"groups":1' "audit groups"
assert_contains "$out" '"rules":2' "audit rules"
assert_contains "$out" '"firing":1' "audit firing"
assert_contains "$out" '"pending":1' "audit pending"
assert_contains "$out" '"unhealthy":1' "audit unhealthy"
assert_contains "$out" '"missing_severity":1' "audit missing_severity"
