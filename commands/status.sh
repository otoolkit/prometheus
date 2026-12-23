#!/usr/bin/env bash
#
# status 子命令：健康检查与版本信息（只读）。

cmd_status() {
  local __inst="" __json=0 __health="" __info="" __ver="" __rev="" __go=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __health=$(prometheus_http_get "${PRTB_I_URL}/-/healthy") || return $?
  __info=$(prometheus_http_get "${PRTB_I_URL}/api/v1/status/buildinfo") || return $?
  __ver=$(printf '%s' "$__info" | jq -r '.data.version // ""')
  __rev=$(printf '%s' "$__info" | jq -r '.data.revision // ""')
  __go=$(printf '%s' "$__info" | jq -r '.data.goVersion // ""')
  if [ "$__json" = "1" ]; then
    printf '{"instance":"%s","healthy":true,"version":"%s","revision":"%s","go_version":"%s"}\n' \
      "$(prometheus_json_escape "$PRTB_I_NAME")" "$(prometheus_json_escape "$__ver")" "$(prometheus_json_escape "$__rev")" "$(prometheus_json_escape "$__go")"
  else
    printf 'instance: %s\n' "$PRTB_I_NAME"
    printf 'healthy: true\n'
    printf 'version: %s\n' "$__ver"
    printf 'revision: %s\n' "$__rev"
    printf 'go_version: %s\n' "$__go"
  fi
  return 0
}

prtb_cmd status "健康检查与版本信息（只读）" "status [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
