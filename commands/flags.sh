#!/usr/bin/env bash
#
# flags 子命令：查看 Prometheus 启动参数（敏感字段脱敏，只读）。

cmd_flags() {
  local __inst="" __json=0 __raw=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_get "${PRTB_I_URL}/api/v1/status/flags") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s' "$__raw" | jq -c '.data | to_entries | map({name:.key, value:(if (.key|test("password|secret|token|key";"i")) then "***" else .value end)})'
  else
    printf '%s' "$__raw" | jq -r '.data | to_entries[] | "\(.key)=\(if (.key|test("password|secret|token|key";"i")) then "***" else .value end)"'
  fi
  return 0
}

prtb_cmd flags "查看启动参数（敏感字段脱敏，只读）" "flags [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
