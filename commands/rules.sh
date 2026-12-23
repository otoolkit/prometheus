#!/usr/bin/env bash
#
# rules 子命令：查看告警规则组与状态（只读）。

cmd_rules() {
  local __inst="" __json=0 __raw=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_get "${PRTB_I_URL}/api/v1/rules?type=alert") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s' "$__raw" | jq -c '[.data.groups[] | {name:.name, file:.file, rules:[(.rules // [])[] | {name:.name, state:.state, health:.health, alerts:((.alerts // [])|length)}]}]'
  else
    printf 'GROUP\tRULE\tSTATE\tHEALTH\tALERTS\n'
    printf '%s' "$__raw" | jq -r '.data.groups[] as $g | ($g.rules // [])[] | "\($g.name)\t\(.name)\t\(.state // "-")\t\(.health // "-")\t\((.alerts // [])|length)"'
  fi
  return 0
}

prtb_cmd rules "查看告警规则组与状态（只读）" "rules [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
