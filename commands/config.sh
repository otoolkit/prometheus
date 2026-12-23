#!/usr/bin/env bash
#
# config 子命令：查看运行配置（YAML 敏感字段脱敏，只读）。

cmd_config() {
  local __inst="" __json=0 __raw="" __yaml="" __red=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_get "${PRTB_I_URL}/api/v1/status/config") || return $?
  __yaml=$(printf '%s' "$__raw" | jq -r '.data.yaml // ""')
  __red=$(printf '%s\n' "$__yaml" | prometheus_redact_yaml)
  if [ "$__json" = "1" ]; then
    jq -n -c --arg yaml "$__red" '{redacted:true, yaml:$yaml}'
  else
    printf '%s\n' "$__red"
  fi
  return 0
}

prtb_cmd config "查看运行配置（敏感字段脱敏，只读）" "config [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
