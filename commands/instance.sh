#!/usr/bin/env bash
#
# instance 子命令：实例配置管理（KEY=VALUE；不 source）。

cmd_instance() {
  local __act=""
  cli_opt_init
  cli_opt __inst_env --env 1
  cli_opt __inst_url --url 1
  cli_opt __inst_credential_file --credential-file 1
  cli_opt __inst_external_url --external-url 1
  cli_opt __inst_deployment --deployment 1
  cli_opt __inst_service --service 1
  cli_opt __inst_tags --tags 1
  cli_opt __inst_yes --yes -y
  cli_opt __inst_force --force -f
  cli_opts "$@" || return $?
  __act=${SK_OPTS_LEFT[0]:-list}
  case "$__act" in
    list) _prtb_inst_list ;;
    path) prometheus_instance_dir ;;
    show) _prtb_inst_show "${SK_OPTS_LEFT[1]:-}" ;;
    add) _prtb_inst_add "${SK_OPTS_LEFT[1]:-}" ;;
    use) _prtb_inst_use "${SK_OPTS_LEFT[1]:-}" ;;
    current) _prtb_inst_current ;;
    remove) _prtb_inst_remove "${SK_OPTS_LEFT[1]:-}" ;;
    validate) _prtb_inst_validate "${SK_OPTS_LEFT[1]:-}" ;;
    *)
      prometheus_suggest_action "$__act" list path show add use current remove validate
      return "$SK_USAGE"
      ;;
  esac
  return $?
}

_prtb_inst_list() {
  local __d="" __c="" __f="" __n=""
  __d=$(prometheus_instance_dir) || return $?
  __c=$(prometheus_instance_current 2>/dev/null || true)
  printf '%-20s %s\n' NAME STATUS
  if [ -d "$__d" ]; then
    for __f in "$__d"/*.conf; do
      [ -e "$__f" ] || continue
      __n=$(basename "$__f" .conf)
      if [ "$__n" = "$__c" ]; then printf '%-20s %s\n' "$__n" "current"; else printf '%-20s %s\n' "$__n" ""; fi
    done
  fi
  return 0
}

_prtb_inst_show() {
  local __n=${1:-} __f=""
  [ -n "$__n" ] || { log_error "用法: prometheustoolbox instance show NAME"; return "$SK_USAGE"; }
  __f=$(prometheus_instance_file "$__n") || { log_error "实例名非法: $__n"; return "$SK_USAGE"; }
  [ -r "$__f" ] || { log_error "实例不存在: $__n"; return "$SK_PRECOND"; }
  cat "$__f"
  return 0
}

_prtb_inst_add() {
  local __name=${1:-} __dir="" __file="" __content=""
  [ -n "$__name" ] || { log_error "用法: prometheustoolbox instance add NAME [选项]"; return "$SK_USAGE"; }
  prometheus_instance_valid_name "$__name" || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  __dir=$(prometheus_instance_dir) || return $?
  __file=$(prometheus_instance_file "$__name") || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  if [ -e "$__file" ] && [ "${__inst_force:-}" != "1" ]; then log_error "实例已存在: ${__name}（加 --force 覆盖）"; return "$SK_PRECOND"; fi
  local __v_engine="prometheus"
  local __v_env="${__inst_env:-}"
  local __v_url="${__inst_url:-http://127.0.0.1:9090}"
  local __v_credential_file="${__inst_credential_file:-}"
  local __v_external_url="${__inst_external_url:-}"
  local __v_deployment="${__inst_deployment:-systemd}"
  local __v_service="${__inst_service:-prometheus}"
  local __v_tags="${__inst_tags:-}"
  if [ -n "$__v_env" ]; then prometheus_validated validate_single_line "$__v_env" || return $?; fi
  if [ -n "$__v_url" ]; then prometheus_validated validate_single_line "$__v_url" || return $?; fi
  if [ -n "$__v_credential_file" ]; then prometheus_validated validate_single_line "$__v_credential_file" || return $?; fi
  if [ -n "$__v_external_url" ]; then prometheus_validated validate_single_line "$__v_external_url" || return $?; fi
  if [ -n "$__v_deployment" ]; then prometheus_validated validate_single_line "$__v_deployment" || return $?; fi
  if [ -n "$__v_service" ]; then prometheus_validated validate_single_line "$__v_service" || return $?; fi
  if [ -n "$__v_tags" ]; then prometheus_validated validate_single_line "$__v_tags" || return $?; fi
  fs_ensure_dir "$__dir" 700 || return "$SK_ERR"
  __content=$(printf 'PRTB_ENGINE=%s\nPRTB_ENV=%s\nPRTB_URL=%s\nPRTB_CREDENTIAL_FILE=%s\nPRTB_EXTERNAL_URL=%s\nPRTB_DEPLOYMENT=%s\nPRTB_SERVICE=%s\nPRTB_TAGS=%s\n' "$__v_engine" "$__v_env" "$__v_url" "$__v_credential_file" "$__v_external_url" "$__v_deployment" "$__v_service" "$__v_tags")
  fs_atomic_write "$__file" "$__content" 600 || return "$SK_ERR"
  log_ok "已保存实例配置: $__name"
  printf '%s\n' "$__file"
  return 0
}

_prtb_inst_use() {
  local __n=${1:-} __f="" __d=""
  [ -n "$__n" ] || { log_error "用法: prometheustoolbox instance use NAME"; return "$SK_USAGE"; }
  __f=$(prometheus_instance_file "$__n") || { log_error "实例名非法: $__n"; return "$SK_USAGE"; }
  [ -r "$__f" ] || { log_error "实例不存在: $__n"; return "$SK_PRECOND"; }
  __d=$(prometheus_instance_dir) || return $?
  fs_atomic_write "$__d/.current" "$__n" 644 || return "$SK_ERR"
  log_ok "已切换当前实例: $__n"
  return 0
}

_prtb_inst_current() {
  local __n=""
  __n=$(prometheus_instance_current) || { log_error "未设置当前实例（prometheustoolbox instance use NAME）"; return "$SK_PRECOND"; }
  printf '%s\n' "$__n"
  return 0
}

_prtb_inst_remove() {
  local __n=${1:-} __f="" __d="" __c=""
  [ -n "$__n" ] || { log_error "用法: prometheustoolbox instance remove NAME --yes"; return "$SK_USAGE"; }
  [ "${__inst_yes:-}" = "1" ] || { log_error "危险操作需显式 --yes: instance remove $__n"; return "$SK_PRECOND"; }
  __f=$(prometheus_instance_file "$__n") || { log_error "实例名非法: $__n"; return "$SK_USAGE"; }
  [ -r "$__f" ] || { log_error "实例不存在: $__n"; return "$SK_PRECOND"; }
  __d=$(prometheus_instance_dir) || return $?
  rm -f "$__f"
  __c=$(prometheus_instance_current 2>/dev/null || true)
  if [ "$__c" = "$__n" ]; then rm -f "$__d/.current"; fi
  log_ok "已删除实例配置: $__n"
  return 0
}

_prtb_inst_validate() {
  local __name=${1:-} __file="" __fail=0 __val=""
  [ -n "$__name" ] || __name=$(prometheus_instance_current 2>/dev/null || true)
  [ -n "$__name" ] || { log_error "未指定实例（instance validate NAME 或先 instance use NAME）"; return "$SK_PRECOND"; }
  __file=$(prometheus_instance_file "$__name") || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  [ -r "$__file" ] || { log_error "实例不存在: $__name"; return "$SK_PRECOND"; }
  __val=$(prometheus_profile_get "$__file" PRTB_URL "")
  if [ -n "$__val" ]; then printf '[ OK ] URL 已配置\n'; else printf '[FAIL] 缺少必填项 URL\n'; __fail=$((__fail + 1)); fi
  if [ "$__fail" -gt 0 ]; then return "$SK_ERR"; fi
  log_ok "实例配置有效: $__name"
  return 0
}

prtb_cmd instance "实例配置管理（list/show/add/use/current/remove/validate）" \
  "instance [list|path|show NAME|add NAME|use NAME|current|remove NAME --yes|validate [NAME]]" \
  --group "实例管理" --risk low
