#!/usr/bin/env bash
#
# alerts 子命令：查看当前活动告警（只读）。

cmd_alerts() {
  local __inst="" __json=0 __raw=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_get "${PRTB_I_URL}/api/v1/alerts") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s' "$__raw" | jq -c '[.data.alerts[] | {alertname:(.labels.alertname // ""), state:(.state // ""), severity:(.labels.severity // ""), activeAt:(.activeAt // "")}]'
  else
    printf 'ALERTNAME\tSTATE\tSEVERITY\tACTIVE_AT\n'
    printf '%s' "$__raw" | jq -r '.data.alerts[] | "\(.labels.alertname // "-")\t\(.state // "-")\t\(.labels.severity // "-")\t\(.activeAt // "-")"'
  fi
  return 0
}

prtb_cmd alerts "查看当前活动告警（只读）" "alerts [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
