#!/usr/bin/env bash
#
# prometheus_query.sh —— Prometheus 领域辅助层：实例装载、Bearer 凭证安全请求、JSON 解析。

prometheus_which() {
  local __t=${1:-} __base="" __cand=""
  [ -n "$__t" ] || return 1
  case "$__t" in
    */*) [ -x "$__t" ] && { printf '%s\n' "$__t"; return 0; }; return 1 ;;
  esac
  for __base in "${OTOOLKIT_DEPS_DIR:-}" "${PRTB_HOME:-}/deps" "$(prometheus_conf PRTB_DEPS_DIR "")"; do
    [ -n "$__base" ] || continue
    __cand="$__base/bin/$__t"
    if [ -x "$__cand" ]; then printf '%s\n' "$__cand"; return 0; fi
  done
  __cand=$(command -v "$__t" 2>/dev/null) || __cand=""
  if [ -n "$__cand" ]; then printf '%s\n' "$__cand"; return 0; fi
  return 1
}

prometheus_instance_load() {
  local __want=${1:-} __cur="" __name="" __file=""
  if [ -n "$__want" ]; then __name="$__want"; else
    __cur=$(prometheus_instance_current 2>/dev/null) || { log_error "未设置当前实例（prometheustoolbox instance use NAME）"; return "$SK_PRECOND"; }
    __name="$__cur"
  fi
  __file=$(prometheus_instance_file "$__name") || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  [ -r "$__file" ] || { log_error "实例不存在: $__name"; return "$SK_PRECOND"; }
  PRTB_I_NAME="$__name"
  PRTB_I_FILE="$__file"
  PRTB_I_URL=$(prometheus_profile_get "$__file" PRTB_URL "http://127.0.0.1:9090")
  PRTB_I_URL=${PRTB_I_URL%/}
  PRTB_I_CRED=$(prometheus_profile_get "$__file" PRTB_CREDENTIAL_FILE "")
  PRTB_I_ENV=$(prometheus_profile_get "$__file" PRTB_ENV "")
  return 0
}

# prometheus_http_get URL —— 请求 Prometheus HTTP API；凭证通过 curl --config 临时文件传入，不进命令行参数/日志
prometheus_http_get() {
  local __url=${1:-} __bin="" __cfg="" __token="" __out="" __rc=0
  [ -n "$__url" ] || return "$SK_USAGE"
  __bin=$(prometheus_which "$(prometheus_conf PRTB_CLIENT curl)") || { log_error "缺少工具: curl"; return "$SK_PRECOND"; }
  if [ -n "${PRTB_I_CRED:-}" ]; then
    [ -r "$PRTB_I_CRED" ] || { log_error "凭证文件不可读: $PRTB_I_CRED"; return "$SK_PRECOND"; }
    __token=$(head -n 1 "$PRTB_I_CRED" 2>/dev/null | tr -d '\r\n')
    case "$__token" in
      '' | *\"* | *$'\n'*) log_error "凭证文件格式无效"; return "$SK_PRECOND" ;;
    esac
  fi
  if [ -n "$__token" ]; then
    __cfg=$(mktemp "${TMPDIR:-/tmp}/prtb-curl.XXXXXX") || return "$SK_ERR"
    chmod 600 "$__cfg"
    printf 'header = "Authorization: Bearer %s"\n' "$__token" >"$__cfg"
    __out=$(run_timeout "${PRTB_QUERY_TIMEOUT:-10}" "$__bin" -fsS --max-time 8 --config "$__cfg" "$__url" 2>/dev/null) || __rc=$?
    rm -f "$__cfg"
  else
    __out=$(run_timeout "${PRTB_QUERY_TIMEOUT:-10}" "$__bin" -fsS --max-time 8 "$__url" 2>/dev/null) || __rc=$?
  fi
  [ "$__rc" -eq 0 ] || { log_error "Prometheus 请求失败: ${__url}（rc=${__rc}）"; return "$SK_NET"; }
  printf '%s' "$__out"
  return 0
}

prometheus_require_jq() {
  if ! prometheus_which jq >/dev/null 2>&1; then
    log_error "缺少工具: jq（可通过 deps base 依赖包安装）"
    return "$SK_PRECOND"
  fi
  return 0
}

prometheus_redact_yaml() {
  awk '
    {
      low = tolower($0)
      if (low ~ /(password|secret|token|bearer)[ \t]*:/) {
        p = index($0, ":")
        if (p > 0) print substr($0, 1, p) " ***"; else print "***"
      } else {
        print $0
      }
    }
  '
}

# prometheus_http_post URL —— POST Prometheus API（凭证传递方式同 GET）
prometheus_http_post() {
  local __url=${1:-} __bin="" __cfg="" __token="" __out="" __rc=0
  [ -n "$__url" ] || return "$SK_USAGE"
  __bin=$(prometheus_which "$(prometheus_conf PRTB_CLIENT curl)") || { log_error "缺少工具: curl"; return "$SK_PRECOND"; }
  if [ -n "${PRTB_I_CRED:-}" ]; then
    [ -r "$PRTB_I_CRED" ] || { log_error "凭证文件不可读: $PRTB_I_CRED"; return "$SK_PRECOND"; }
    __token=$(head -n 1 "$PRTB_I_CRED" 2>/dev/null | tr -d '\r\n')
    case "$__token" in
      '' | *\"* | *$'\n'*) log_error "凭证文件格式无效"; return "$SK_PRECOND" ;;
    esac
  fi
  if [ -n "$__token" ]; then
    __cfg=$(mktemp "${TMPDIR:-/tmp}/prtb-curl.XXXXXX") || return "$SK_ERR"
    chmod 600 "$__cfg"
    printf 'header = "Authorization: Bearer %s"\n' "$__token" >"$__cfg"
    __out=$(run_timeout "${PRTB_QUERY_TIMEOUT:-10}" "$__bin" -fsS --max-time 8 -X POST --config "$__cfg" "$__url" 2>/dev/null) || __rc=$?
    rm -f "$__cfg"
  else
    __out=$(run_timeout "${PRTB_QUERY_TIMEOUT:-10}" "$__bin" -fsS --max-time 8 -X POST "$__url" 2>/dev/null) || __rc=$?
  fi
  [ "$__rc" -eq 0 ] || { log_error "Prometheus POST 请求失败: ${__url}（rc=${__rc}）"; return "$SK_NET"; }
  printf '%s' "$__out"
  return 0
}
