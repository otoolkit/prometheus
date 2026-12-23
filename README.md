# PrometheusToolbox

[![OToolkit 官网](https://img.shields.io/badge/🌐-OToolkit%20官网-0d7a5f)](https://otoolkit.github.io/)

离线可用、可交互、可扩展的 Prometheus 运维工具箱。

> 当前版本 **0.3.0**：在 0.2.0 只读 API 诊断基础上新增 promtool 配置/规则校验（check）、TSDB 快照保护（snapshot）与告警规则审计（audit）。

> 统一官网：[OToolkit 工具箱矩阵](https://otoolkit.github.io/toolboxes/) · 人工使用：[离线使用指南](https://otoolkit.github.io/usage/) · 可选 AI：[AI 使用指南](https://otoolkit.github.io/ai-guide/) / [llms.txt](https://otoolkit.github.io/llms.txt) · 所属组织：[OToolkit](https://github.com/otoolkit)

> 离线、无 AI 也能完整使用：直接运行 `prometheustoolbox` 进入交互菜单，`prometheustoolbox --help` / `doctor` / `cheat` 均随包提供。

## 快速开始

    ./bin/prometheustoolbox --help
    ./bin/prometheustoolbox version
    ./bin/prometheustoolbox doctor
    ./bin/prometheustoolbox llms

    ./bin/prometheustoolbox instance add demo --url http://127.0.0.1:9090
    ./bin/prometheustoolbox instance use demo
    ./bin/prometheustoolbox instance validate demo
    ./bin/prometheustoolbox info
    ./bin/prometheustoolbox ping

    ./bin/prometheustoolbox status --json
    ./bin/prometheustoolbox targets --json
    ./bin/prometheustoolbox rules --json
    ./bin/prometheustoolbox alerts --json
    ./bin/prometheustoolbox tsdb --json
    ./bin/prometheustoolbox flags --json
    ./bin/prometheustoolbox config --json
    ./bin/prometheustoolbox labels --json
    ./bin/prometheustoolbox related --json

    ./bin/prometheustoolbox check /etc/prometheus/prometheus.yml
    ./bin/prometheustoolbox check rules.yml --rules --json
    ./bin/prometheustoolbox snapshot --apply --yes
    ./bin/prometheustoolbox audit --json

## 命令

| 命令 | 说明 |
|---|---|
| `version` | 打印工具箱、API 与 ShellKit 版本 |
| `doctor` | 运行环境与工具链自检 |
| `llms` | 打印离线 AI 参考（docs/llms.txt） |
| `ai [guide\|commands\|recipes]` | AI Agent 机器接口 |
| `cheat [list\|show TOPIC]` | 离线命令速查 |
| `instance` | 实例配置管理（list/path/show/add/use/current/remove/validate） |
| `info [-i NAME]` | 工具箱与实例概况（只读） |
| `ping [-i NAME]` | 实例连通性/可用性探测 |
| `health [scope] [--json]` | 基础健康巡检（退出码 1 表示有 FAIL） |
| `status [-i NAME] [--json]` | 健康检查与版本信息（只读） |
| `targets [-i NAME] [--json]` | 抓取目标与健康状态 |
| `rules [-i NAME] [--json]` | 告警规则组与状态 |
| `alerts [-i NAME] [--json]` | 当前活动告警 |
| `tsdb [-i NAME] [--json]` | TSDB head 统计 |
| `flags [-i NAME] [--json]` | 启动参数（敏感字段脱敏） |
| `config [-i NAME] [--json]` | 运行配置 YAML（敏感字段脱敏） |
| `labels [-i NAME] [--json]` | 标签名称清单 |
| `related [--json]` | OToolkit 生态相关工具箱与联动提示 |
| `check FILE [--rules] [--json]` | 使用 promtool 校验配置或规则文件 |
| `snapshot [-i NAME] [--apply --yes] [--json]` | 触发 TSDB 快照（默认演练） |
| `audit [-i NAME] [--json]` | 告警规则健康与标签审计（只读） |
| `extend` | 扩展管理（list/path/new/doc） |
| `embed` | 嵌出基础库到其他工程（to DIR / api） |
| `api` | 打印公开 API |

## 安全约定

- 新命令均为只读 HTTP API 查询；`status` 访问 `/-/healthy` 与 buildinfo，其余读取 Prometheus HTTP API。
- 若配置了实例凭证文件，第一行作为 Bearer Token，通过 `curl --config` 临时文件（600 权限，用后删除）传递，不出现在命令行参数与日志中。
- `flags` 对 password/secret/token/key 字段统一脱敏为 `***`；`config` 对 YAML 中 password/secret/token/bearer 行脱敏。
- 依赖 `jq` 解析 JSON；工具查找顺序遵循 deps 约定：`$OTOOLKIT_DEPS_DIR/bin` → `<home>/deps/bin` → `PRTB_DEPS_DIR/bin` → `PATH`。
- `check` 使用 `promtool`（可由 deps 提供），文件不可读返回 3、校验失败返回 1；`snapshot` 默认演练，`--apply` 必须同时 `--yes` 才会 POST 管理员快照接口。

## 与 OToolkit 生态联动

- 离线依赖：`otoolkit/deps` v0.1.0 提供 `promtool` 及 `jq`/`curl` 基础工具；设置 `OTOOLKIT_DEPS_DIR` 后可被优先发现。
- 相关工具箱：`grafana`（告警与看板展示）、`k8s`（集群目标）、`etcd`（etcd 监控）、`linux`（宿主机巡检）；运行 `prometheustoolbox related --json` 查看安装状态。
- 跨项目文档：[工具箱矩阵](https://otoolkit.github.io/toolboxes/) · [离线使用指南](https://otoolkit.github.io/usage/) · [AI 指南](https://otoolkit.github.io/ai-guide/)。

## 典型使用场景

1. 健康巡检：`status --json` 看版本与健康，`targets --json` 找 down 的抓取目标。
2. 告警排查：`alerts --json` 查看当前活动告警，`rules --json` 定位规则组状态。
3. 容量与配置：`tsdb --json` 看 head 序列/样本与高基数指标，`flags`/`config --json` 核查启动参数与配置（自动脱敏）。
4. 配置与审计：`check` 校验本地配置/规则，`audit --json` 统计告警规则 firing/pending/unhealthy/missing_severity；`snapshot --apply --yes` 触发 TSDB 快照。
5. 生态联动：`related --json` 给出 grafana/k8s/etcd/linux/deps 联动建议。

## 实例配置

实例配置保存在 `~/.prometheustoolbox/instances/<name>.conf`，只使用 `KEY=VALUE`，不 `source`。
示例：

    PRTB_ENGINE=prometheus
    PRTB_ENV=production
    PRTB_URL=http://127.0.0.1:9090
    PRTB_ENV=production
    PRTB_SERVICE=prometheus
    PRTB_DEPLOYMENT=systemd

配置文件只保存凭证文件引用，不在命令行传明文口令。

## 工程结构

    bin/prometheustoolbox             入口
    lib/bootstrap.sh       基础层入口（embed / use_toolbox 引用这一层）
    lib/prometheus.sh        领域 API（prometheus_*）
    lib/prometheus_query.sh  领域查询辅助层（实例装载/安全请求/YAML 脱敏）
    lib/registry.sh        命令元数据（prtb_cmd）
    lib/app.sh             应用装配层
    lib/interactive.sh     交互菜单 + REPL
    commands/*.sh          子命令（文件末尾 prtb_cmd 注册）
    ext/                   扩展
    docs/llms.txt          离线 AI 参考
    tests/                 测试
    vendor/shellkit/       ShellKit 1.15.0 副本

## 命名约定

- 仓库 / CLI: `prometheustoolbox`
- 产品名: `PrometheusToolbox`
- 工程变量前缀: `PRTB_*`；命令注册: `prtb_cmd`；领域 API: `prometheus_*`
- 数据目录: `~/.prometheustoolbox/`；日志: `~/.local/share/prometheustoolbox/logs`

## 开发

    make test        # 全部测试
    make lint        # shellcheck（装了才跑）
    make fmt         # shfmt 只检查不改
    make version     # 打印版本
    make completion  # 输出 bash 补全脚本

贡献前请先读 `AGENTS.md`。
