#!/usr/bin/env bash
#
# targets 子命令：查看抓取目标与健康状态（只读）。

cmd_targets() {
  local __inst="" __json=0 __raw=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_get "${PRTB_I_URL}/api/v1/targets?state=active") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s' "$__raw" | jq -c '[.data.activeTargets[] | {instance:(.labels.instance // .scrapeUrl), job:(.labels.job // ""), health:.health, scrapeUrl:.scrapeUrl, lastError:(.lastError // "")}]'
  else
    printf 'JOB\tINSTANCE\tHEALTH\tLAST_ERROR\n'
    printf '%s' "$__raw" | jq -r '.data.activeTargets[] | "\(.labels.job // "-")\t\(.labels.instance // .scrapeUrl)\t\(.health)\t\(.lastError // "")"'
  fi
  return 0
}

prtb_cmd targets "查看抓取目标与健康状态（只读）" "targets [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
