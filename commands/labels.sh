#!/usr/bin/env bash
#
# labels 子命令：列出标签名称（只读）。

cmd_labels() {
  local __inst="" __json=0 __raw=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_get "${PRTB_I_URL}/api/v1/labels") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s' "$__raw" | jq -c '.data'
  else
    printf '%s' "$__raw" | jq -r '.data[]'
  fi
  return 0
}

prtb_cmd labels "列出标签名称（只读）" "labels [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
