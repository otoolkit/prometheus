#!/usr/bin/env bash
# 回归：ping 配置了凭证文件时必须走 curl --config（带 Bearer），且凭证不进 argv。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"

ENTRY="$TEST_ROOT/bin/prometheustoolbox"
WORK=$(mktemp -d "${TEST_TMP_ROOT}/prom-ping.XXXXXX")
export HOME="$WORK/home"
mkdir -p "$HOME" "$WORK/bin"
export PRTB_LOG_DIR="$WORK/logs"
export FAKE_LOG="$WORK/curl.log"
: >"$FAKE_LOG"

cat >"$WORK/bin/fake-curl" <<'SH'
#!/usr/bin/env bash
printf 'ARGS:%s\n' "$*" >>"${FAKE_LOG:?}"
cfg=""; prev=""
for a in "$@"; do
  [ "$prev" = "--config" ] && cfg="$a"
  prev="$a"
done
if [ -n "$cfg" ] && [ -r "$cfg" ] && grep -q 'Authorization: Bearer TOPSECRET_TOKEN' "$cfg" 2>/dev/null; then
  printf 'CFG_TOKEN=1\n' >>"${FAKE_LOG:?}"
fi
[ "${MOCK_PING_FAIL:-0}" = "1" ] && exit 22
printf 'Prometheus Server is Healthy.\n'
exit 0
SH
chmod +x "$WORK/bin/fake-curl"
export PRTB_CLIENT="$WORK/bin/fake-curl"

printf 'TOPSECRET_TOKEN\n' > "$WORK/prom.token"
chmod 600 "$WORK/prom.token"

assert_exit_code 0 "$ENTRY" instance add demo --url http://127.0.0.1:9090 --credential-file "$WORK/prom.token"
assert_exit_code 0 "$ENTRY" instance use demo

# CASE: 有凭证时 ping 通过 --config 带 Bearer，且密码不出现在参数里
: >"$FAKE_LOG"
out=$("$ENTRY" ping -i demo 2>&1)
assert_exit_code 0 "$ENTRY" ping -i demo
assert_contains "$out" "健康接口可访问" "ping reports healthy"
log=$(cat "$FAKE_LOG")
assert_contains "$log" "--config" "ping passes curl config"
assert_contains "$log" "CFG_TOKEN=1" "ping config carries bearer token"
assert_not_contains "$log" "TOPSECRET_TOKEN" "ping never puts token in argv"

# CASE: 探测失败仍返回网络错误(4)
rc=0
MOCK_PING_FAIL=1 "$ENTRY" ping -i demo >/dev/null 2>&1 || rc=$?
assert_eq "4" "$rc" "ping failure returns 4"

# CASE: 实例不存在仍是 3
assert_exit_code 3 "$ENTRY" ping -i no-such-instance
