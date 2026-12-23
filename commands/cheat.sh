#!/usr/bin/env bash
#
# cheat 子命令：离线命令速查。动作：list（默认）| show TOPIC

cmd_cheat() {
  local __action=""
  cli_opt_init
  cli_opts "$@" || return $?
  __action=${SK_OPTS_LEFT[0]:-list}
  case "$__action" in
    list) cheat_list ;;
    show)
      if [ -z "${SK_OPTS_LEFT[1]:-}" ]; then
        log_error "用法: prometheustoolbox cheat show <topic>"
        return "$SK_USAGE"
      fi
      cheat_show "${SK_OPTS_LEFT[1]}"
      ;;
    *)
      prometheus_suggest_action "$__action" list show
      return "$SK_USAGE"
      ;;
  esac
  return $?
}

cheat_list() {
  cat <<'EOF'
targets    抓取目标
rules      规则与告警
tsdb       存储与基数
config     配置校验
backup     快照备份
ops        工具箱只读巡检命令
related    OToolkit 生态联动
EOF
  return 0
}

cheat_show() {
  local __topic=${1:-}
  case "$__topic" in
    targets)
      cat <<'EOF'
curl -s http://127.0.0.1:9090/api/v1/targets
curl -s http://127.0.0.1:9090/api/v1/targets/metadata
EOF
      ;;
    rules)
      cat <<'EOF'
curl -s http://127.0.0.1:9090/api/v1/rules
curl -s http://127.0.0.1:9090/api/v1/alerts
promtool check rules /etc/prometheus/rules/*.yml
EOF
      ;;
    tsdb)
      cat <<'EOF'
curl -s http://127.0.0.1:9090/api/v1/status/tsdb
curl -s http://127.0.0.1:9090/api/v1/status/runtimeinfo
curl -s http://127.0.0.1:9090/api/v1/status/walreplay
EOF
      ;;
    config)
      cat <<'EOF'
promtool check config /etc/prometheus/prometheus.yml
curl -s http://127.0.0.1:9090/api/v1/status/config
EOF
      ;;
    backup)
      cat <<'EOF'
curl -XPOST http://127.0.0.1:9090/api/v1/admin/tsdb/snapshot
curl -s http://127.0.0.1:9090/api/v1/status/flags
EOF
      ;;
    ops)
      cat <<'EOF'
prometheustoolbox status --json
prometheustoolbox targets --json
prometheustoolbox rules --json
prometheustoolbox alerts --json
prometheustoolbox tsdb --json
prometheustoolbox audit --json
prometheustoolbox check /etc/prometheus/prometheus.yml
EOF
      ;;
    related)
      cat <<'EOF'
prometheustoolbox related --json
prometheustoolbox related
EOF
      ;;
    *)
      prometheus_suggest_action "$__topic" targets rules tsdb config backup ops related
      return "$SK_USAGE"
      ;;
  esac
  return 0
}

prtb_cmd cheat "离线命令速查" "cheat [list|show TOPIC]" \
  --group "收集与工具" --risk low
