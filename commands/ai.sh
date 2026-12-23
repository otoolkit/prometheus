#!/usr/bin/env bash
#
# ai 子命令 —— 给 AI agent 的机器接口。动作：guide（默认）| commands | recipes

cmd_ai() {
  local __action=""
  cli_opt_init
  cli_opts "$@" || return $?
  __action=${SK_OPTS_LEFT[0]:-guide}
  case "$__action" in
    guide) ai_guide || return $? ;;
    commands) ai_commands || return $? ;;
    recipes) ai_recipes || return $? ;;
    *)
      prometheus_suggest_action "$__action" guide commands recipes
      return "$SK_USAGE"
      ;;
  esac
  return 0
}

ai_guide() {
  cat <<'EOF'
# PrometheusToolbox AI 使用指南

- 机器可读命令清单: prometheustoolbox ai commands
- 任务配方: prometheustoolbox ai recipes
- 完整离线参考: prometheustoolbox llms
- 优先只读命令；变更类命令必须显式 --apply/--yes 并经过确认。
- stdout 只输出数据；日志与进度在 stderr。
- --json 输出为单行合法 JSON；巡检命令退出码 1 表示有 FAIL 项。
- 退出码: 0 成功 / 1 一般错误或巡检 FAIL / 2 用法错 / 3 前置不满足 / 4 网络失败 / 5 校验失败。
EOF
  return 0
}

ai_commands() {
  local __i=0 __total=0
  __total=${#PRTB_REG_NAME[@]}
  printf '# name\tgroup\trisk\trequires\tusage\tdesc\n'
  while [ "$__i" -lt "$__total" ]; do
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
      "${PRTB_REG_NAME[$__i]}" "${PRTB_REG_GROUP[$__i]}" \
      "${PRTB_REG_RISK[$__i]}" "${PRTB_REG_REQUIRES[$__i]}" \
      "${PRTB_REG_USAGE[$__i]}" "${PRTB_REG_DESC[$__i]}"
    __i=$((__i + 1))
  done
  return 0
}

ai_recipes() {
  cat <<'EOF'
# task	command	note
一屏概况	prometheustoolbox info	只读；输出当前实例与客户端信息
健康巡检	prometheustoolbox health all --json	退出码 1=有 FAIL 项；stdout 单行 JSON
注册实例	prometheustoolbox instance add prod-prom --url http://127.0.0.1:9090	文件写入 ~/.prometheustoolbox/instances
连通性探测	prometheustoolbox ping -i prod-prom	请求 /-/healthy
实例校验	prometheustoolbox instance validate prod-prom	检查必填字段
离线速查	prometheustoolbox cheat show tsdb	输出 TSDB 状态查询命令
状态总览	prometheustoolbox status --json	健康与版本
抓取目标	prometheustoolbox targets --json	目标健康与错误
规则告警	prometheustoolbox rules --json / alerts --json	规则组与活动告警
TSDB 基数	prometheustoolbox tsdb --json	head 统计与高基数指标
参数配置	prometheustoolbox flags --json / config --json	自动脱敏
标签清单	prometheustoolbox labels --json	标签名称
生态联动	prometheustoolbox related --json	grafana/k8s/etcd/linux/deps
配置校验	prometheustoolbox check FILE [--rules]	promtool 校验配置/规则
TSDB 快照	prometheustoolbox snapshot --apply --yes	默认演练；需显式 --yes
规则审计	prometheustoolbox audit --json	firing/pending/unhealthy/missing_severity
EOF
  return 0
}

prtb_cmd ai "AI 机器接口（guide/commands/recipes）" "ai [guide|commands|recipes]" \
  --group "扩展与基础" --risk low
