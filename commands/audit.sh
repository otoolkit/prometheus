#!/usr/bin/env bash
#
# audit 子命令：告警规则健康与标签审计（只读）。

cmd_audit() {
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
    printf '%s' "$__raw" | jq -c '{instance:$inst, groups:((.data.groups // [])|length), rules:([.data.groups[]?.rules[]?]|length), firing:([.data.groups[]?.rules[]?.alerts[]? | select(.state == "firing")]|length), pending:([.data.groups[]?.rules[]?.alerts[]? | select(.state == "pending")]|length), unhealthy:([.data.groups[]?.rules[]? | select((.health // "") != "ok")]|length), missing_severity:([.data.groups[]?.rules[]? | select((.labels.severity // "") == "")]|length)}' --arg inst "$PRTB_I_NAME"
  else
    printf '%s' "$__raw" | jq -r --arg inst "$PRTB_I_NAME" '"instance: \($inst)\ngroups: \((.data.groups // [])|length)\nrules: \([.data.groups[]?.rules[]?]|length)\nfiring: \([.data.groups[]?.rules[]?.alerts[]? | select(.state == "firing")]|length)\npending: \([.data.groups[]?.rules[]?.alerts[]? | select(.state == "pending")]|length)\nunhealthy: \([.data.groups[]?.rules[]? | select((.health // "") != "ok")]|length)\nmissing_severity: \([.data.groups[]?.rules[]? | select((.labels.severity // "") == "")]|length)"'
  fi
  return 0
}

prtb_cmd audit "告警规则健康与标签审计（只读）" "audit [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
