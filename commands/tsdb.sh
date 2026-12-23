#!/usr/bin/env bash
#
# tsdb 子命令：查看 TSDB head 统计（只读）。

cmd_tsdb() {
  local __inst="" __json=0 __raw=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  prometheus_instance_load "$__inst" || return $?
  prometheus_require_jq || return $?
  __raw=$(prometheus_http_get "${PRTB_I_URL}/api/v1/status/tsdb") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s' "$__raw" | jq -c '{headStats:.data.headStats, seriesCountByMetricName:.data.seriesCountByMetricName}'
  else
    printf '%s' "$__raw" | jq -r '"head_series: \(.data.headStats.numSeries // 0)\nhead_samples: \(.data.headStats.numSamples // 0)\n", (.data.seriesCountByMetricName[:5][]? | "metric: \(.name) series=\(.value)")'
  fi
  return 0
}

prtb_cmd tsdb "查看 TSDB head 统计（只读）" "tsdb [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
