#!/usr/bin/env bash
#
# bootstrap.sh —— PrometheusToolbox 基础层入口（给别人引用的唯一入口）。
# 只装配能力，不装配界面；公开 API（prometheus_* / prtb_*）破坏性改动会升 PRTB_API_VERSION。

__prtb_self=${BASH_SOURCE[0]}
while [ -L "$__prtb_self" ]; do
  __prtb_linkdir=$(cd -P "$(dirname "$__prtb_self")" &>/dev/null && pwd)
  __prtb_self=$(readlink "$__prtb_self")
  case "$__prtb_self" in
    /*) ;;
    *) __prtb_self="$__prtb_linkdir/$__prtb_self" ;;
  esac
done
PRTB_ROOT="$(cd -P "$(dirname "$__prtb_self")/.." &>/dev/null && pwd)"
export PRTB_ROOT
unset __prtb_self __prtb_linkdir

PRTB_HOME="${PRTB_HOME:-$PRTB_ROOT}"
export PRTB_HOME

PRTB_API_VERSION=1
export PRTB_API_VERSION

. "$PRTB_ROOT/lib/find_shellkit.sh"
if ! load_shellkit "$PRTB_ROOT" "$PRTB_HOME"; then
  return 3 2>/dev/null || exit 3
fi

. "$PRTB_ROOT/lib/prometheus.sh"
. "$PRTB_ROOT/lib/prometheus_query.sh"
. "$PRTB_ROOT/lib/registry.sh"

if ! declare -F _t >/dev/null 2>&1; then
  _t() { printf '%s' "${1:-}"; }
fi
