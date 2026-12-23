#!/usr/bin/env bash
#
# check 子命令：使用 promtool 校验本地 Prometheus 配置/规则文件。

cmd_check() {
  local __json=0 __rules=0 __file="" __kind="config" __bin="" __out="" __rc=0 __valid="false"
  cli_opt_init
  cli_opt __rules --rules
  cli_opt __json --json
  cli_opts "$@" || return $?
  __file=${SK_OPTS_LEFT[0]:-}
  [ -n "$__file" ] || { log_error "用法: prometheustoolbox check FILE [--rules] [--json]"; return "$SK_USAGE"; }
  [ -r "$__file" ] || { log_error "文件不可读: $__file"; return "$SK_PRECOND"; }
  if [ "$__rules" = "1" ]; then __kind="rules"; fi
  if ! __bin=$(prometheus_which promtool 2>/dev/null); then
    log_error "SKIP: 缺少 promtool（可通过 otoolkit/deps 依赖包安装）"
    if [ "$__json" = "1" ]; then printf '{"available":false,"type":"%s","file":"%s"}\n' "$__kind" "$(prometheus_json_escape "$__file")"; fi
    return "$SK_PRECOND"
  fi
  if [ "$__kind" = "rules" ]; then
    __out=$(run_timeout 20 "$__bin" check rules "$__file" 2>&1) || __rc=$?
  else
    __out=$(run_timeout 20 "$__bin" check config "$__file" 2>&1) || __rc=$?
  fi
  [ "$__rc" -eq 0 ] && __valid="true"
  if [ "$__json" = "1" ]; then
    printf '{"available":true,"type":"%s","file":"%s","valid":%s,"exit_code":%s,"output":"%s"}\n' \
      "$__kind" "$(prometheus_json_escape "$__file")" "$__valid" "$__rc" "$(prometheus_json_escape "$__out")"
  else
    printf 'type: %s\n' "$__kind"
    printf 'file: %s\n' "$__file"
    printf 'valid: %s\n' "$__valid"
    printf '%s\n' "$__out"
  fi
  [ "$__rc" -eq 0 ] || return "$SK_ERR"
  return 0
}

prtb_cmd check "使用 promtool 校验配置/规则文件" "check FILE [--rules] [--json]" \
  --group "巡检与诊断" --risk low
