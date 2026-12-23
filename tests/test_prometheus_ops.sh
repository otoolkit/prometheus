#!/usr/bin/env bash
# prometheus 领域命令测试：mock curl + JSON fixtures；验证 JSON 契约与凭证/敏感信息不外泄。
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
cfg=""
url=""
prev=""
for a in "$@"; do
  [ "$prev" = "--config" ] && cfg="$a"
  case "$a" in http://*|https://*) url="$a" ;; esac
  prev="$a"
done
if [ -n "$cfg" ]; then
  if grep -q '^header = "Authorization: Bearer ' "$cfg" 2>/dev/null; then printf 'AUTH=1\n' >>"$FAKE_LOG"; fi
fi
case "$url" in
  */healthy) printf 'Prometheus Server is Healthy.\n' ;;
  *buildinfo) printf '%s\n' '{"status":"success","data":{"version":"3.17.0","revision":"abc123","goVersion":"go1.24"}}' ;;
  */targets*) printf '%s\n' '{"status":"success","data":{"activeTargets":[{"labels":{"job":"node","instance":"10.0.0.1:9100"},"scrapeUrl":"http://10.0.0.1:9100/metrics","health":"up","lastError":""},{"labels":{"job":"etcd","instance":"10.0.0.2:2379"},"scrapeUrl":"http://10.0.0.2:2379/metrics","health":"down","lastError":"connection refused"}]}}' ;;
  */rules*) printf '%s\n' '{"status":"success","data":{"groups":[{"name":"node.rules","file":"/etc/prometheus/node.yml","rules":[{"name":"HighCPU","state":"firing","health":"ok","alerts":[{"state":"firing"}]}]}]}}' ;;
  */alerts) printf '%s\n' '{"status":"success","data":{"alerts":[{"labels":{"alertname":"HighCPU","severity":"critical"},"state":"firing","activeAt":"2026-12-22T10:00:00Z"}]}}' ;;
  */tsdb) printf '%s\n' '{"status":"success","data":{"headStats":{"numSeries":123,"numSamples":456},"seriesCountByMetricName":[{"name":"up","value":10},{"name":"http_requests_total","value":50}]}}' ;;
  */flags) printf '%s\n' '{"status":"success","data":{"config.file":"/etc/prometheus/prometheus.yml","web.enable-lifecycle":"true","web.secret-key":"supersecretflag"}}' ;;
  */status/config) printf '%s\n' '{"status":"success","data":{"yaml":"global:\n  scrape_interval: 15s\nbasic_auth:\n  username: monitor\n  password: supersecretyaml\n"}}' ;;
  */labels) printf '%s\n' '{"status":"success","data":["__name__","job","instance"]}' ;;
  *) printf '{"status":"error"}\n'; exit 22 ;;
esac
SH
chmod +x "$WORK/bin/fake-curl"
export PRTB_CLIENT="$WORK/bin/fake-curl"
TOKEN="$WORK/token"
printf 'fake-prom-token\n' >"$TOKEN"
chmod 600 "$TOKEN"

assert_exit_code 0 "$ENTRY" instance add demo --url http://127.0.0.1:9090 --credential-file "$TOKEN"
assert_exit_code 0 "$ENTRY" instance use demo

out=$("$ENTRY" status --json 2>/dev/null)
assert_contains "$out" '"healthy":true' "status healthy"
assert_contains "$out" '"version":"3.17.0"' "status version"

out=$("$ENTRY" targets --json 2>/dev/null)
assert_contains "$out" '"job":"node"' "targets job"
assert_contains "$out" '"health":"up"' "targets health"

out=$("$ENTRY" rules --json 2>/dev/null)
assert_contains "$out" '"name":"HighCPU"' "rules name"
out=$("$ENTRY" alerts --json 2>/dev/null)
assert_contains "$out" '"alertname":"HighCPU"' "alerts name"

out=$("$ENTRY" tsdb --json 2>/dev/null)
assert_contains "$out" '"numSeries":123' "tsdb numSeries"

out=$("$ENTRY" flags --json 2>/dev/null)
assert_contains "$out" '"name":"web.secret-key"' "flags key"
assert_contains "$out" '"value":"***"' "flags masked"
assert_not_contains "$out" "supersecretflag" "flags no secret"

out=$("$ENTRY" config --json 2>/dev/null)
assert_contains "$out" "password: ***" "config redacted"
assert_not_contains "$out" "supersecretyaml" "config no secret"

out=$("$ENTRY" labels --json 2>/dev/null)
assert_contains "$out" '"job"' "labels job"

out=$("$ENTRY" related --json 2>/dev/null)
assert_contains "$out" '"cli":"grafanatoolbox"' "related grafana"

assert_not_contains "$(cat "$FAKE_LOG")" "fake-prom-token" "token not in argv/log"
assert_contains "$(cat "$FAKE_LOG")" "AUTH=1" "auth header via config file"
assert_exit_code 3 "$ENTRY" status -i no-such
