# OpenCode Mobile

> [opencode](https://github.com/sst/opencode) 的非官方 iOS 客户端。原生 SwiftUI，支持 **iOS 15 及以上**，无第三方依赖。

[![iOS Build](https://github.com/ssx-computer/opencode-ioscilent/actions/workflows/ios.yml/badge.svg)](https://github.com/ssx-computer/opencode-ioscilent/actions/workflows/ios.yml)

![风格还原预览](docs/preview.png)

界面按 opencode 2.4.1 的源码还原：配色取自 `packages/tui/src/theme/assets/opencode.json`，排版、圆角与密度取自 `packages/ui/src/styles/theme.css`；交互则按移动端重排，而不是把桌面布局硬压进 390pt。

---

## 它能做什么

**连接**
- 多服务器管理，密码写入钥匙串（Keychain），地址/目录存本地
- 支持 `x-opencode-directory`，同一台服务上按项目目录开会话
- 连接前 `GET /api/info` 探活，401 / 超时 / DNS 失败给出可读错误
- 回到前台自动恢复 SSE，断线指数退避重连

**会话**
- 按「今天 / 昨天 / 最近七天 / 更早」分组，运行中的会话带呼吸点
- 搜索（服务端 `search`）、归档/恢复、分页加载、重命名、删除、新建
- 分叉（fork）会话并直接进入新会话

**对话**
- 用户 / 助手 / 推理 / 工具 / Shell / 压缩 / 系统 / 结束标记全部按类型渲染
- 自写 Markdown 渲染：标题、列表、引用、表格、链接、行内代码、围栏代码
- 轻量语法高亮（Swift / TS / JS / Python / Go / Rust / SQL / Bash / JSON…）
- 统一 Diff 渲染，新增/删除按 opencode 的 diff 色板着色
- 工具卡片：图标、参数摘要、耗时、状态、输入、输出、diff、todo 清单
- 推理块可折叠，默认展开与否跟随设置
- SSE 增量逐字输出 + 忙碌时 3s 轮询兜底；上滑后不再强制跟随，可点「最新」回到底部

**输入**
- 自适应高度多行输入（iOS 15 用 `UITextView` 包装）
- 图片（相册）与文件（文档）附件，压缩后编码为 `data:` URL 发送
- 斜杠命令联想，走 `/command` 接口而不是普通 prompt
- 模型 / Agent 切换，写入会话并在页头回显
- 忙碌时发送键变为中断键（`/interrupt`）

**审批与其它**
- 输入框上方一次性审批条；多条请求进入「待审批」列表
- 允许一次 / 总是允许 / 拒绝，实时回传
- 深色 / 浅色 / 跟随系统，正文字号 85%–130%，触感反馈开关
- Diff 面板、压缩上下文、复制会话 ID、iPad 与横屏适配

---

## 服务端准备

客户端只连 HTTP API，需要先在一台电脑上跑起 opencode server：

```bash
# 建议始终设置密码；不设置时服务端无鉴权
export OPENCODE_SERVER_PASSWORD='your-secret'
opencode serve --hostname 0.0.0.0 --port 4096
```

手机与电脑处于同一局域网，在 App 里填 `192.168.x.x:4096` 与上面的密码即可。跨网络使用时请套 Tailscale / 反向代理并启用 HTTPS。

## 构建

1. 用 Xcode 打开 `OpenCodeMobile.xcodeproj`
2. 在 *Signing & Capabilities* 选择自己的 Team，按需修改 `PRODUCT_BUNDLE_IDENTIFIER`（默认 `ai.opencode.mobile`）
3. 选择 iOS 15+ 模拟器或真机运行

命令行：

```bash
xcodebuild -project OpenCodeMobile.xcodeproj \
  -scheme OpenCodeMobile \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  build
```

要求 **Xcode 14 及以上**（代码使用了 Swift 5.7 的 `if let x` 简写）。工程文件由 `scripts/generate_project.py` 生成，增删源文件后重跑即可，无需手工维护 `project.pbxproj`：

```bash
python3 scripts/generate_project.py
```

---

## 目录结构

```
OpenCodeMobile/
├── OpenCodeMobile.xcodeproj/          # 可直接打开的工程（含共享 scheme）
├── OpenCodeMobile/
│   ├── App/                           # 入口、根视图、连接中状态
│   ├── Core/
│   │   ├── Design/                    # 色板/排版、组件、Markdown、高亮、Diff
│   │   ├── Models/                    # Session/Message/Tool/Permission/Diff/Event
│   │   ├── Networking/                # APIClient、SSE EventStream
│   │   ├── State/                     # AppModel、会话列表、单会话状态机
│   │   └── Utils/                     # Keychain
│   ├── Features/
│   │   ├── Connect/                   # 连接页
│   │   ├── Sessions/                  # 会话列表与行
│   │   ├── Chat/                      # 时间线、消息行、工具卡
│   │   ├── Composer/                  # 输入器、附件、模型/Agent、审批
│   │   └── Settings/                  # 设置与服务器编辑
│   ├── Resources/Assets.xcassets      # AppIcon / AccentColor / 启动色
│   └── Info.plist
├── docs/preview.html / preview.png    # 静态设计预览（可截图）
├── scripts/generate_project.py        # pbxproj 生成器
├── scripts/push.sh                    # 一键推送到 GitHub 并触发编译
├── .github/workflows/ios.yml          # macOS runner 上真实 xcodebuild
├── tools/typecheck/                   # 在 Linux 上做全量类型检查（不参与构建）
└── tools/validate_project.py          # pbxproj 引用类型校验（CI 首步执行）
```

## 与 opencode 的对接

**鉴权**：HTTP Basic，用户名固定 `opencode`，密码即 `OPENCODE_SERVER_PASSWORD`。多目录场景通过 `x-opencode-directory` 头声明工作目录。

| 用途 | 方法 | 路径 |
| --- | --- | --- |
| 服务信息 / 探活 | GET | `/api/info` |
| 会话列表 / 新建 | GET / POST | `/api/session` |
| 会话详情 / 改名 / 归档 / 删除 | GET / PATCH / DELETE | `/api/session/{id}` |
| 分叉 | POST | `/api/session/{id}/fork` |
| 消息列表 | GET | `/api/session/{id}/message?order=desc` |
| 发送消息 | POST | `/api/session/{id}/prompt` |
| 斜杠命令 | POST | `/api/session/{id}/command` |
| 中断 / 压缩 | POST | `/api/session/{id}/interrupt`、`/compact` |
| 切换模型 / Agent | POST | `/api/session/{id}/model`、`/agent` |
| 权限列表 / 回复 | GET / POST | `/api/session/{id}/permission` … `/{requestID}/reply` |
| 会话 Diff | GET | `/api/session/{id}/diff` |
| 模型 / Agent / 命令目录 | GET | `/api/model`、`/api/agent`、`/api/command` |
| 事件流 | GET (SSE) | `/api/event?types=…` |

**事件**：订阅 `session.status`、`session.text.delta`、`session.reasoning.delta`、`session.tool.called|success|failed`、`session.message.content.updated`、`session.usage.updated`、`permission.asked|replied` 以及会话生命周期事件。服务端明确声明事件流是易失的（慢消费者溢出、断线丢事件），因此：

- 文本/推理 delta 只用于即时渲染；
- 其余持久状态一律以 REST 重新拉取为准，事件只触发 250ms 去抖刷新；
- 会话忙碌时每 3 秒轮询兜底，避免错过结束事件导致界面卡在 working。

**流式去重**：`text.ended` 后重新拉取，若持久文本以 liveBuffer 结尾则清空缓冲；新一段文本开始时重置缓冲，保证多段文字不与持久内容重复。

## 设计还原

| Token | Dark | 用途 |
| --- | --- | --- |
| background | `#0A0A0A` | 页面底色 |
| panel | `#141414` | 输入区、工具卡、侧栏 |
| element | `#1E1E1E` | 用户气泡、chip、按钮 |
| border | `#242424` / `#3C3C3C` | 细线 / 控件描边 |
| text | `#EEEEEE` | 正文 |
| muted / faint | `#808080` / `#606060` | 次级信息 |
| accent | `#FAB283` | 主色（桃） |
| interactive | `#5C9CF5` | 链接、可点文字 |
| reasoning | `#9D7CD8` | 思考块 |
| success / warning / error | `#7FD88F` / `#F5A742` / `#E06C75` | 状态 |

字体：正文 SF Pro，标签与代码 SF Mono；小标签统一大写 + `0.9pt` 字距；圆角 4/8/12；几乎不用阴影，靠 1px 边框与色阶分层——与 opencode 终端界面的克制感保持一致。

## iOS 15 兼容取舍

- 导航用 `NavigationView`（未用 iOS 16 的 `NavigationStack`）
- 输入框用 `UITextView` 包装，因为 `TextEditor` 在 iOS 15 无法去掉背景
- 相册用 `UIImagePickerController`（`PhotosPicker` 需要 iOS 16）
- 输入栏用 `safeAreaInset` 贴在键盘上方
- 未使用 `scrollContentBackground`、`presentationDetents`、`toolbarBackground` 等 iOS 16 API

## 验证情况

**已通过**：`./tools/typecheck/run.sh` 对 40 个文件做全量类型检查，**0 error / 0 warning**。做法是在 Linux 上编译一套 SwiftUI / UIKit / Combine 桩模块（签名与真实框架一致，含 `@MainActor` 隔离），再对全部源码跑 `swiftc -typecheck`——类型、参数标签、泛型推导、协议一致性、并发隔离都会被真正检查，详见 [tools/typecheck/README.md](tools/typecheck/README.md)。

这套检查期间修掉了三个真实问题：`ChatStore` / `SessionListStore` 缺 `import Combine`；`ToolCallRow` 对字典调 `.prettyPrinted`（该方法在 `AnyJSON` 上）；`ToastCenter` 在并发闭包里捕获 `weak self` 后又取值。

另外，`MarkdownParser` 与 `UnifiedDiff.parse` 在 Linux 上编译并实际运行过，输出正确。

**已编译通过**：在 GitHub Actions 的 `macos-15` runner 上用 **Xcode 16.4 / iOS 18 SDK** 跑真实 `xcodebuild`（iOS Simulator，关闭签名）：

```
** BUILD SUCCEEDED **    78 秒，0 error，1 条无害提示
```

产出的 `.app` 已验证：Mach-O universal（x86_64 + arm64），`MinimumOSVersion = 15.0`，`CFBundleIdentifier = ai.opencode.mobile`，`Assets.car` 与 AppIcon 均正常生成。构建 artifact 里同时有 `build.log` 和可直接装进模拟器的 `.app`。

这一步确实抓到过一个桩模块查不出的问题：`Resources` 阶段直接引用了 `Assets.xcassets` 的 `PBXFileReference`，而该位置必须是 `PBXBuildFile`，Xcode 因此判定「工程已损坏」。生成器已修，并加了 `tools/validate_project.py` 做引用类型校验（见下）。

**仍未验证**：布局观感与运行时行为。编译通过只说明类型、API 可用性、资源打包、链接都没问题，界面长什么样、交互手感如何，还得装到模拟器里看。

## 编译

本机（macOS + Xcode 15 及以上）：

```bash
xcodebuild -project OpenCodeMobile.xcodeproj -scheme OpenCodeMobile \
  -destination 'platform=iOS Simulator,name=iPhone 15' build
```

或者交给 GitHub Actions：推到 `main` 即触发，也可在 Actions 页面手动 `Run workflow`。推送脚本：

```bash
GH_TOKEN=ghp_xxx ./scripts/push.sh
```

Token 需要 `repo` + `workflow` 权限（fine-grained 则是 Contents 与 Workflows 读写），因为改动 `.github/workflows/` 属于 workflow 范围。

## 安装到真机（IPA）

> **先确认下哪个文件**
>
> | 用途 | Artifact | 二进制 platform |
> | --- | --- | --- |
> | 装到 iPhone / iPad | `OpenCodeMobile-ipa` → `OpenCodeMobile-unsigned.ipa` | `2` = iOS |
> | 放进 Mac 模拟器 | `SIMULATOR-ONLY-do-not-install-on-device` | `7` = iOS Simulator |
>
> 两个包体积、图标几乎一样，但 `LC_BUILD_VERSION.platform` 不同。模拟器包装到真机后，
> dyld 会在启动瞬间拒绝加载系统库：
>
> ```
> Library not loaded: '/usr/lib/libSystem.B.dylib'
> Reason: tried: '/usr/lib/libSystem.B.dylib' (wrong platform to load into process)
> ```
>
> 现象就是"点开秒退"。TrollStore 不校验 platform，会照装不误，所以这个坑很容易踩。
> 自己验证：
>
> ```bash
> python3 tools/verify_ipa.py OpenCodeMobile-unsigned.ipa
> ```

CI 的 `ipa` job 每次都会产出 `OpenCodeMobile-unsigned.ipa`（Release 配置，`generic/platform=iOS`，arm64，`platform=2`）。

- **未签名 IPA 不能直接双击安装**，iOS 要求有效的 provisioning profile
- 自签后再装：Sideloadly、AltStore、爱思助手
- **TrollStore（越狱设备）**：直接装，无需重签。把 ipa 存进「文件」App → TrollStore 右上角 `+` → Install IPA File。要求 iOS 14.0b2–16.6.1 / 16.7 RC(20H18) / 17.0
- 想要 CI 直接出可安装的 IPA，在仓库 Secrets 里配这几项，job 会自动切换成签名流程：

| Secret | 内容 |
| --- | --- |
| `SIGNING_P12_BASE64` | 导出的 `.p12` 证书，`base64 -i cert.p12` 的结果 |
| `SIGNING_P12_PASSWORD` | 导出 `.p12` 时设的密码 |
| `PROVISIONING_PROFILE_BASE64` | `.mobileprovision` 文件，`base64 -i xxx.mobileprovision` |
| `APPLE_TEAM_ID` | 开发者账号的 Team ID（10 位） |

配齐后走 `archive` + 自动签名，产出 `OpenCodeMobile-signed.ipa`，用 Xcode 或 Apple Configurator 装到已注册的设备上。免费账号同样可用（7 天有效期，最多 3 个 App）。

## 已知限制

- opencode 的 HTTP API 仍标注 experimental，2.x 小版本间可能调整字段；模型解码对未知字段与未知消息类型是宽容的
- 消息分页假设 `order=desc` + `cursor.next` 指向更早一页；若服务端调整游标语义，只需改 `ChatStore.loadOlder`
- 为连接局域网自建服务，`Info.plist` 允许明文 HTTP（`NSAllowsArbitraryLoads`）。上架或公网使用请改为 HTTPS 并收紧 ATS
- 附件上限 18MB（服务端 20MB），图片压到长边 1600px / JPEG 0.82
- 未实现：终端 PTY、MCP OAuth、语音、会话导入导出、快照回滚（revert）、通知推送

## License

客户端代码 MIT。opencode 本身同样以 MIT 发布，商标与界面版权归其作者所有；本项目与 SST 无隶属关系。
