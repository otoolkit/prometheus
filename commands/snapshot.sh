#!/usr/bin/env bash
#
# snapshot 子命令：触发 TSDB 快照（默认演练；--apply --yes 执行）。

cmd_snapshot() {
  local __inst="" __json=0 __apply=0 __yes=0 __endpoint="" __raw="" __name=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __apply --apply
  cli_opt __yes --yes -y
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  __endpoint="${PRTB_I_URL}/api/v1/admin/tsdb/snapshot"
  if [ "$__apply" != "1" ]; then
    if [ "$__json" = "1" ]; then
      printf '{"applied":false,"instance":"%s","endpoint":"%s"}\n' "$(prometheus_json_escape "$PRTB_I_NAME")" "$(prometheus_json_escape "$__endpoint")"
    else
      printf 'mode: dry-run\n'
      printf 'instance: %s\n' "$PRTB_I_NAME"
      printf 'endpoint: %s\n' "$__endpoint"
      printf '%s\n' '加 --apply --yes 才会触发 TSDB 快照'
    fi
    return 0
  fi
  [ "$__yes" = "1" ] || { log_error "危险操作需显式 --yes: snapshot"; return "$SK_PRECOND"; }
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_post "$__endpoint") || return $?
  __name=$(printf '%s' "$__raw" | jq -r '.data.name // ""')
  if [ "$__json" = "1" ]; then
    printf '{"applied":true,"instance":"%s","endpoint":"%s","snapshot":"%s"}\n' \
      "$(prometheus_json_escape "$PRTB_I_NAME")" "$(prometheus_json_escape "$__endpoint")" "$(prometheus_json_escape "$__name")"
  else
    printf 'applied: %s\n' "$__endpoint"
    printf 'snapshot: %s\n' "$__name"
  fi
  return 0
}

prtb_cmd snapshot "触发 TSDB 快照（默认演练；--apply --yes 执行）" "snapshot [-i INSTANCE] [--apply] [--yes] [--json]" \
  --group "备份与恢复" --risk high
