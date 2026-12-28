#!/usr/bin/env bash
# 单命令帮助：<cmd> --help / -h / help <cmd> / <cmd> <action> --help 都应可用且退出 0。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"
ENTRY="$TEST_ROOT/bin/prometheustoolbox"
export HOME="$TEST_TMP_ROOT/home-prometheus-help"
mkdir -p "$HOME"

# CASE: <cmd> --help 与 -h
out=$("$ENTRY" status --help 2>/dev/null)
assert_exit_code 0 "$ENTRY" status --help
assert_contains "$out" "Usage: prometheustoolbox status" "subcommand --help prints Usage"
assert_exit_code 0 "$ENTRY" status -h

# CASE: help <cmd> 等价入口
out2=$("$ENTRY" help status 2>/dev/null)
assert_exit_code 0 "$ENTRY" help status
assert_eq "$out" "$out2" "help <cmd> output matches"

# CASE: 未知命令报用法错(2)
assert_exit_code 2 "$ENTRY" help definitely-not-a-command
assert_exit_code 2 "$ENTRY" definitely-not-a-command --help
