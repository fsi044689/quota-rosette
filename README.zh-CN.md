<p align="center">
  <img src="Resources/Brand/QuotaRosette.svg" width="168" alt="QuotaRosette 标志">
</p>

<h1 align="center">QuotaRosette</h1>

<p align="center"><strong>在 Mac 菜单栏一眼查看 Codex 与 Claude 配额。</strong></p>

<p align="center">
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-000000?logo=apple">
  <img alt="Swift 6.2" src="https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/License-MIT-blue.svg"></a>
</p>

<p align="center"><a href="README.md">English</a></p>

QuotaRosette 是围绕已有 [CC Switch](https://github.com/farion1231/cc-switch) 配置构建的原生、本地优先 macOS 菜单栏监控器，用于查看 Codex、Claude 和 Sub2API 配额。它只读访问 CC Switch SQLite 数据库，独立查询每个受支持的用量端点，并提供 `usage-monitor` JSON CLI。

GUI 会在每次应用启动时自动跟随系统首选语言：首个语言标识以 `zh` 开头时使用中文；其他所有语言或无首选语言时统一使用英文。应用内不提供手动语言切换。

## 界面截图

<p align="center">
  <img src="docs/images/overview.png" width="700" alt="QuotaRosette 概览模式，显示官方额度圆环和 Sub2API 当日消费轨">
</p>
<p align="center"><strong>概览</strong></p>

<p align="center">
  <img src="docs/images/all.png" width="520" alt="QuotaRosette 全部模式，显示官方与 Sub2API 的详细额度轨">
</p>
<p align="center"><strong>全部</strong></p>

<p align="center"><sub>截图继续使用中文 GUI，其中的 provider 名称、用量、上限、余额和重置时间均为合成数据。</sub></p>

## 支持矩阵

| 来源 | 监控哪些 CC Switch provider | 凭据/配置来源 | 菜单栏指标 |
|---|---|---|---|
| Codex Official | 所有分类为 `official` 且采用 ChatGPT 登录的 Codex provider | `~/.cc-switch/cc-switch.db` 中 provider 的 `settings_config` | 仅 5 小时用量率 |
| Codex Sub2API | 当前 model provider 同时配置了 `base_url` 和 `experimental_bearer_token` 的多个 Codex provider | CC Switch `settings_config` 内嵌 TOML；direct token 配置优先于残留 OAuth 数据 | 仅当日美元用量 / 当日美元上限 |
| Claude Official | 仅当前生效且分类为 `official` 的 Claude provider | provider 身份来自 CC Switch；凭据优先读取 Keychain 的 `Claude Code-credentials`，仅在条目不存在时回退 `~/.claude/.credentials.json` | 仅 5 小时用量率 |

其他 Claude provider 和其他 CC Switch 应用不会被监控。QuotaRosette 只观察 CC Switch 状态，不负责增删、编辑、切换或重新登录 provider。

### 概览与全部

- **概览**显示 official provider 的 5 小时、7 天圆环，以及每个 Sub2API provider 的当日用量/上限。常见的 3 个 official 加 2 个 Sub2API 布局为 420 x 376 pt；其他数量下高度按内容适配。
- **全部**显示服务返回的全部 official 用量窗口，以及可用的余额、积分、额外用量和 Sub2API 日/周/月订阅指标。窗口随字段增高，达到 620 pt 上限后滚动。
- Sub2API `daily_usage` 历史和模型维度统计会保留在 CLI JSON 中，但应用当前不绘制历史图表。

### 刷新、缓存与错误

应用会在启动、每 120 秒、系统唤醒、本地日期切换和手动操作时刷新。距最近快照不足 30 秒的非强制刷新会跳过。各 provider 独立并发查询，因此单个来源失败不会隐藏其他成功来源。

启动时从 `~/Library/Application Support/AIUsageMonitor/snapshot.json` 加载上次快照。网络、超时、限流或服务端瞬时失败时，会保留该 provider 上次成功值并标记为**缓存/陈旧**；非瞬时认证或配置错误只替换对应 provider。CC Switch 数据库读取失败会显示来源警告，并保留已载入的快照。

24 x 22 pt 菜单栏标签默认每 5 秒轮换启用的 provider，也可改为 3 秒。圆环严格使用支持矩阵中的同一指标：

| 圆环状态 | 含义 |
|---|---|
| 实线底槽与进度弧 | 新鲜数据；低于 70% 用品牌色，70% 至低于 90% 用橙色，90% 及以上用红色 |
| 起点刻度 | 新鲜且精确为 0% |
| 虚线底槽与变暗进度弧 | 瞬时刷新失败，当前显示陈旧值 |
| 橙色缺口环 | 非瞬时 provider 错误 |
| 淡色双半环 | 没有可用主指标 |

同类 provider 会显示小编号角标。菜单标签采用事件驱动渲染，只在 provider 状态、轮换或系统外观变化时重新生成，没有持续更新视图或动画。

## 运行要求

运行应用：

- macOS 13 Ventura 或更高版本
- 已安装并配置 CC Switch，数据库位于 `~/.cc-switch/cc-switch.db`
- 能访问相应官方服务和/或用户配置的 Sub2API endpoint

从源码构建：

- Xcode 26.2 与 Swift 6.2
- Xcode/macOS 提供的 macOS SDK、命令行工具和系统 SQLite

## 从 Release 安装

1. 从 [v0.1.0 release](https://github.com/fsi044689/quota-rosette/releases/tag/v0.1.0) 下载 `QuotaRosette-v0.1.0-macos-arm64-adhoc.zip` 及对应 `.sha256` 文件。
2. 在下载目录中用终端校验：

   ```bash
   shasum -a 256 -c QuotaRosette-v0.1.0-macos-arm64-adhoc.zip.sha256
   ```

3. 解压并将 `QuotaRosette.app` 移到 `/Applications`。
4. 当前 release 仅为 ad-hoc 签名，没有 Developer ID 签名或公证。按住 Control 点击或右键点击应用，选择**打开**，再确认**打开**。这是当前版本预期的首次 Gatekeeper 打开方式。

当前源码构建已支持登录时启动，但已发布的 v0.1.0 二进制尚不包含此功能。该功能默认关闭，且必须先将 QuotaRosette 移到 `/Applications`。移动后可使用应用设置菜单的**启动**分区。ad-hoc 签名构建能否注册取决于 macOS 是否接受当前签名；若服务不可用或需要批准，请使用应用提供的按钮检查**系统设置 > 通用 > 登录项**。

v0.1.0 二进制为 Apple silicon (`arm64`)，不是 Universal binary，也不通过 Mac App Store 分发。

首次刷新 Claude 时，macOS 可能询问 QuotaRosette 是否可以访问 Keychain 中的 `Claude Code-credentials`。需要 Claude 用量时请选择**允许**。拒绝只影响 Claude，Codex 和 Sub2API 仍会独立工作。QuotaRosette 不会修改该条目。

## 从源码构建

```bash
git clone https://github.com/fsi044689/quota-rosette.git
cd quota-rosette
swift test
scripts/build-app.sh
open dist/QuotaRosette.app
```

`scripts/build-app.sh` 使用 release 配置构建、生成 `dist/QuotaRosette.app`、打包并校验菜单图标，最后进行 ad-hoc 签名；它不会生成 Developer ID 签名，也不会提交公证。

## 命令行

CLI 仍名为 `usage-monitor`：

```bash
swift run usage-monitor providers
swift run usage-monitor usage
swift run usage-monitor usage --provider <cc-switch-provider-id>
swift run usage-monitor usage --compact
swift run usage-monitor providers --db /path/to/cc-switch.db
```

构建 release CLI：

```bash
swift build -c release --product usage-monitor
.build/release/usage-monitor --help
```

CLI 以 JSON 输出快照或 provider 描述。输出模型不包含凭据、API key、账号 ID 或邮箱。

## 隐私与安全

QuotaRosette 没有遥测、分析、广告、更新服务或项目自有后端。它使用 `SQLITE_OPEN_READONLY` 打开 CC Switch SQLite。token 仅在请求期间留在内存，不会进入公开模型、CLI JSON、快照缓存、`UserDefaults` 或应用日志。

用量查询必然会把凭据发送到固定官方 endpoint（`chatgpt.com`、`api.anthropic.com`）或用户在 CC Switch 中配置的 Sub2API endpoint。应用当前设置了 `NSAllowsArbitraryLoads=true`，这个宽泛的 ATS 例外允许明文 HTTP；若 Sub2API 在公网使用 HTTP，其 bearer token 与响应可能在无 TLS 保护下传输。请只使用可信 HTTPS endpoint。

本地快照包含 provider ID、名称、当前状态元数据、时间、用量和服务错误；目录权限强制为 `0700`，文件为 `0600`。用户禁用的 provider ID 和界面偏好保存在应用 `UserDefaults` 的兼容性 `AIUsageMonitor.*` key 下。精确路径和清理方法见[隐私文档](docs/PRIVACY.md)，漏洞报告方式见[安全策略](SECURITY.md)。

QuotaRosette 依赖未公开的 CC Switch schema 和 OpenAI/Anthropic 订阅内部 API，它们可能随时变化。本项目独立、非官方，也不受 CC Switch、OpenAI 或 Anthropic 背书。

## 文档

- [架构](docs/ARCHITECTURE.md)
- [故障排查](docs/TROUBLESHOOTING.md)
- [隐私](docs/PRIVACY.md)
- [参与贡献](CONTRIBUTING.md)
- [支持](SUPPORT.md)
- [发布流程](docs/RELEASING.md)
- [第三方声明](THIRD_PARTY_NOTICES.md)

## 许可

QuotaRosette 源代码采用 [MIT License](LICENSE)。第三方代码和仅用于识别的品牌资源适用独立条款，详见[第三方声明](THIRD_PARTY_NOTICES.md)。
