# Goal v2 验收报告（2026-12-15）

- 分支：`architecture-entropy-20261214`（已推送 origin、合并至 `dev-v2` 并发布 `v0.7.0` 与 `v0.7.1`；记录见 PR #13 与 Releases）
- 验收区间：E-80 至 E-99，共 82 个提交；起点 `d8306b4b`，验收时代码 HEAD `05c866a6`，验收文档提交后 HEAD `c9ac1798`；验收后追加 E-100 至 E-125 共 103 个提交（`c9ac1798..0bed54cc`，本地分支，不含合并提交）；E-115 最终门禁复跑时代码 HEAD `f13618c0`，E-116、E-117 追加测试与 Web 门禁记录，E-118 第三方审查交接清单，E-119 通过 GitHub Actions 验证 Windows 与 iOS 构建并更新 19 条未收录路径，E-120 完成 PR 全矩阵与 CI 修复，E-121 把 iOS 最低系统版本统一为 16.0，E-122 完成模拟器首批页面走查，E-123 深度简化凭据存储并在正常签名模拟器构建验证 Keychain 读写，E-124 完成合并前收口、合并 PR #13 至 `dev-v2` 并发布 `v0.7.0`，E-125 定位并修复 `v0.7.0` 正式渠道首屏白屏后发布 `v0.7.1`（修复提交 `fd12b841`、版本提交 `0bed54cc`；`v0.7.0` 合并提交 `2888d4e4`、`v0.7.1` 合并提交与 tag 见 Releases）
- 交付物：设计令牌四端生成物（5 个）、两个工作区包、结构依赖读数、12 页面列表卡与分区卡统一、键盘焦点环、Apple 与 HarmonyOS 原生轨道改造、30 项守卫与双门禁
- 所有命令在本机 macOS 27.3、Flutter 3.44.9、Xcode 27.2（SDK 27.2）、Flutter-OH 3.44.9+ohos-1.0.0、DevEco SDK 26.0.0 下执行；E-100 原始日志保存在 `.scratch/e100/`，E-111 与 E-115 复测日志保存在 `.scratch/e111/`、`.scratch/e115/`（均已进 `.gitignore`）

> 追加记录（2026-12-15，E-101 至 E-125）：验收之后补充 `reduceMotion` 终态直达与动效令牌收口，裸 `Curves.` 引用由 2 处降到 0；把容器、运行时与设置的 10 处配置表单分区卡改为 `SectionCard`，手写 `Card(` 由 50 降到 40；两名只读红队分别审查 E-80 至 E-90 与 E-91 至 E-102，返修横向依赖守卫（补相对路径、删除未使用引用、迁出公共账号入口，最终 10 条边 10 处 import）、模块徽标色单一来源（模块令牌 14 → 17、MASTER 双向核对、系统控制入口与抽屉改用生成令牌、令牌总数 61）、焦点环外描、基础认证删除二次确认、域名页缓存错误 Toast、系统日志空卡片、三处 `await` 后 `mounted` 校验、HarmonyOS 颜色守卫覆盖 3/4/6/8 位十六进制与 `0x` 数值颜色，并修正引用旧路径的文档；收口剩余展示 Minor（负载均衡窄屏摘要与未知算法、SSL CA 操作区单行、回收站状态去重）并修复零时长 `AnimatedSize` 在减弱动态折叠时的布局期异常；网站重定向与基础认证两页按上游结构还原列表映射与删除请求体，补齐新增、编辑、校验与全局启用开关；负载均衡页补齐创建、编辑、服务器条目校验与源文件原文编辑；重定向页补启用停用开关与源文件原文编辑；基础认证页增加路径规则页签、创建、编辑、删除与校验；HarmonyOS 模块入口图标在深色模式下按亮度向白色提亮到 3:1 以上并加入守卫规则；两个工作区包各补包内独立测试（缓存 11 例、令牌 4 例）并纳入单元门禁；E-111 复测 macOS Release、iOS 模拟器 Debug 与 Web Release 构建，并重测 macOS 冷启动；E-112 服务器列表改用 `GridRow`/`GridCol` 接入 4/8/12 栏响应式栅格并加入守卫规则；E-113 完成 12 页面代码级逐页核对，收口升级页、终端连接状态色、wget 辅助页与路径选择图标，新增 Material 状态命名色守卫；E-114 在 Windows 宿主挂载 `DesignTokens.xaml`、生成 29 个语义与模块色画刷，破坏性确认按钮改用语义危险色并加入令牌消费守卫，`dotnet build` 受本机环境限制未执行；E-115 在 `f13618c0` 复跑全部门禁与构建并补全 E-100 至 E-114 提交清单；E-116 补充桌面核心页面键盘 Tab 遍历回归（重定向页、基础认证页、服务器表单）；E-117 执行 Web 三条专项门禁（Chrome 测试、`build:web`、`check:web`），三项通过；E-118 补第三方审查交接清单并核对未决项；E-119 通过 GitHub Actions 验证 Windows 构建与 137 项原生测试（0 错误）、修复 iOS 构建入口并验证 `ModulePageInventoryTests` 通过，同时按 1Panel 源码与历史把 19 条未收录路径处理为 13 条已登记归类路径，浏览器配置、Ollama 刷新与工具箱清理改走当前 1Panel 接口；E-120 创建 Draft PR #13、补齐 PR 全矩阵并修复 CI（Linux 构建、子模块检出、提交消息守卫、golden 容差与测试等待）；E-121 把 iOS 最低系统版本统一为 16.0；E-122 在已有 HarmonyOS 与 iOS 模拟器完成首批核心页面运行时走查；E-123 按用户意见深度简化凭据存储：删除每次保存轮换 credentialId 与 SHA256 键、旧服务器目录三套回退、自定义 Keychain 服务名，改为稳定键 `panel_api_key_<serverId>`、默认 Keychain 配置与真实错误透传，并在正常签名的 iOS 模拟器构建上验证 Keychain 读写；E-124 按第三方审查收紧 UI 守卫上限、让缓存包脱离 Flutter 测试依赖、脱敏公开文档、准备 0.7.0 版本与升级须知，合并 PR #13 至 `dev-v2` 并发布 `v0.7.0`（Android 三 ABI 包）；E-125 定位并修复 `v0.7.0` 正式渠道首屏白屏（水印 Stack 在无水印时收缩为 0×0），新增正式渠道回归用例并发布 `v0.7.1`。UI 门禁用例 1019 → 1069，unit 1975 → 1986，其余验收数据与遗留边界按 E-120 至 E-125 记录更新。详见进度文档 E-101 至 E-125。

## 一、提交清单

| 轮次 | 提交（短哈希） | 主题 |
| --- | --- | --- |
| E-80 | a0410ddc、4deeb35f、ed15c030、28e28cf4 | 设置与面板 SSL 服务迁入核心层，`core_to_features` 77 → 72 |
| E-81 | a1a87275、bed73347、d9d736d4、12219480、11ffa185、d68ad926 | 服务器仓库与模型下沉数据层、AI 仓库与 MCP 服务归位，72 → 62；模型 136 |
| E-82 | 6f985880、b9d97d73、6704b9ea、bc107693 | 虚拟机、终端传输、监控服务上移，62 → 50 |
| E-83 | f8a20867、21d169ca、a99cff2a、f99f174a、b534a335、a08e4273 | 容器、应用、编排、OpenResty、SSH、脚本库六组上移，50 → 33；横向 23 → 19 条边 |
| E-84 | 83c492d1、20180595、29a16dac、70d018fd、84db3a82 | 八服务与三模型归位，33 → 18；模型 139 |
| E-85 | a6fd6f00、de1a6c98、f87f2d02、5b0920b8、258d36f6 | 编排子域并入容器模块，横向 19 → 9 条边；模块 33 → 32 |
| E-86 | 138b0ae1、d98a08b3、f133f8ff | 启用 Dart 3.12 `workspace:`，抽出 `packages/kenpanel_cache` |
| E-87 | 5a25f871、5ea3238e、c7ff2d68 | 抽出 `packages/kenpanel_design_tokens` |
| E-88 | 43150649、5701c8f1、0b6ebfb0、03218986 | 令牌生成器扩到四端，守卫覆盖五个生成物；Swift 令牌加入两条 Runner 目标；Podfile.lock 按 SPM 同步 |
| E-89 | 51c8f87a、61c7557f、7501b33f | 容器 10 页签与编排页切片监听；三模块零侵入重建计数回归 |
| E-90 | ea34a508、7e904e87、fee595b0、65ed5d58、1ea26c65、5772944a | 收口设计系统在途改动；模块徽标色接入生成器与 Flutter 消费侧；守卫新增镜像核对 |
| E-91 | e6e0ef03、fa03db05、42502f8a、c1c28355 | 键盘焦点环与焦点底色；桌面壳层 Tab 遍历回归 |
| E-92 | 518034a3、d6423c64、4bb40a65、a2121315 | 日志条目卡与编排模板卡改用列表卡与标准状态组件 |
| E-93 | 08a80638、06304fba、85b2c4f6、908c4921 | 文件列表卡族六页与传输队列统一 |
| E-94 | d964d81c、ab26b08b、2a94ab37、2df3c316 | 网站条目卡族八页统一 |
| E-95 | ce525406、f92162e1、793cfcd8 | 负载均衡页按上游结构渲染并修正删除请求体，补二次确认 |
| E-96 | 10edaf84、4dd86076、6de2b69a、8a553595 | 数据库子页五页统一 `AppCard` / `SectionCard` 与标准状态 |
| E-97 | 472a17fc、3895208b、c568e229 | Apple 原生浮层提示与状态胶囊改系统玻璃；空态与错误态符号层级渲染 |
| E-98 | 1cd4c24d、d41d4821、c1f9d5ab、82088596 | 网站与日志的配置表单分区卡改 `SectionCard` |
| E-99 | 239bf935、c841aa88、05c866a6 | HarmonyOS 模块入口接入 `DesignTokens`，错误色统一，守卫增三条规则 |
| E-100（补记） | 63b2bf11 | 校正验收报告指标口径 |
| E-101 | 383e697a、7b74d1d4、5e362195、8419cca3、0a05e9da | 减弱动态时翻页、滚动、图表提示与折叠动画直达终态；指标进度条曲线改用动效令牌；补 3 例回归 |
| E-102 | bb12b055、eee288ab、969568d1、e7ed8378、6500d80e、19ae0f51 | 容器、运行时与设置 10 处分区卡改用 `SectionCard`；补容器维护说明文案与分区卡回归 |
| E-103 | ff653b5a、795b8fcc、c576d8c2、d8cf13d5、d1d303c4、dc9e718b、8a5a6352、41016020、c71cc801、b9f7450b、ec591440、483e62b7 | 红队 E-80 至 E-102 返修：依赖守卫相对路径与公共账号入口迁出、日志包名、焦点环外描、基础认证删除确认、域名缓存错误 Toast、系统日志空状态条、三处挂载校验、HarmonyOS 颜色守卫、系统控制模块色 3 条并接入生成令牌；新增 7 例 |
| E-104 | 6850e130、334c45d4、c0630ab6、eea7253a、5a13659a、e0424621、14b24b72、af79dfe3 | 展示细节收口与零时长 `AnimatedSize` 修复；补日志滚动、传输页签、监控折叠 `reduceMotion` 与负载均衡、CA、编排模板回归；新增 6 例 |
| E-105 | fbf0af84、6825c1f7、ebfdaafb、81c6c28d | 重定向页与基础认证页按上游结构还原，补新增、编辑、校验与全局开关；新增 8 例 |
| E-106 | d1884ab6、8c53775f、7ed9651a | 负载均衡页补创建、编辑与源文件编辑；拆分测试文件；新增 5 例 |
| E-107 | 8b27f13b、ab36b3b8、a59b7538、a8a828db | 重定向页补启停开关与源文件编辑；新增 5 个文案键与 3 例 |
| E-108 | 155d6ca1、97d71f7a、923a1375 | 基础认证页补路径规则页签与表单；新增 4 例 |
| E-109 | f1e43c48、7fa4551c | HarmonyOS 深色模块图标按亮度校正对比度并加守卫规则；HAP 47.6MB |
| E-110 | a71cb465、eab0f30a、2b6ec7f1、7e9424a0 | 两个工作区包补包内独立测试（15 例）并纳入单元门禁；unit 1975 → 1990 |
| E-111 | d46ff836 | 当前 HEAD 复测 macOS / iOS / Web 构建与冷启动 |
| E-112 | 47e1bad2、08941f9c | HarmonyOS 服务器列表接入 4/8/12 栏 `GridRow`/`GridCol` 并加守卫规则；HAP 重建 |
| E-113 | 4da271c1、e7afbe5b、21d6610d、1eb53056、db31f016、3c001edb、00728f76、fc6ddfd9 | 12 页面代码级核对，状态色、升级页错误态、wget 页、路径选择与文件预览收口；新增 5 例，UI 1060 → 1065 |
| E-114 | 59a6cb35、b5275897、ec6b56ef、f13618c0 | Windows 令牌生成 29 个画刷、宿主挂载与破坏性确认语义色、令牌消费守卫 |
| E-115 | b104f662 | 在 `f13618c0` 复跑全部门禁与构建，补全 E-100 至 E-114 提交清单与最终门禁小节 |
| E-116 | 1bbb0820、3ca90357 | 桌面核心页面键盘 Tab 遍历回归（重定向页、基础认证页、服务器表单），UI 1065 → 1068 |
| E-117 | 004892a1 | 执行 Web 三条专项门禁：Chrome 测试 10 通过、3 跳过，`pnpm build:web` 57M，`pnpm check:web` 退出 0 |
| E-118 | e83c6d17 | 补第三方审查交接清单与未决项核对（紧凑密度、19 条路径按决策改写） |
| E-119 | 4267a832、d95ae426、3f693c00、7ae3bc6e、25c77a93、5973c58e | GitHub Actions 验证 Windows 与 iOS 构建；浏览器配置、Ollama 刷新、工具箱清理改走当前 1Panel 接口；19 条未收录路径归到 13 条全部登记 |

## 二、终极验收门禁实测

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| 静态分析 | `flutter analyze --no-pub` | `No issues found! (ran in 9.0s)`，退出 0 |
| 架构与文档守卫 | `dart run test/scripts/run_all_guards.dart` | 30 项通过、0 失败，22.5 秒 |
| 基线防上调 | `dart run test/scripts/check_baseline_ratchet.dart --base dev-v2` | 通过；`origin/dev-v2` 缺 6 个基线文件，核对 0/6 后跳过 |
| 大文件报告 | `dart run test/scripts/report_large_files.dart` | 扫描 1150 个 Dart 文件；界面文件超 800 行 0 个；逻辑文件超 500 行 37 个；最大 1061 行（`toolbox_models.dart`）；超 1500 行 0 个 |
| 单元门禁 | `time env RUN_LIVE_API_TESTS=false RUN_INTEGRATION_TESTS=false dart run test/scripts/test_runner.dart unit` | 1975 通过、4 跳过、0 失败，`real 115.28` 秒 |
| UI 门禁 | `time env RUN_LIVE_API_TESTS=false RUN_INTEGRATION_TESTS=false dart run test/scripts/test_runner.dart ui` | 1019 通过、0 跳过、0 失败，`real 88.83` 秒 |
| macOS 发布构建 | `flutter build macos --release --dart-define=STARTUP_BENCH=true` | `✓ Built build/macos/Build/Products/Release/onepanel_client.app (122.1MB)`；`du -sh` 117M，可执行文件 35,497,856 字节，`App.framework` 52M |
| iOS 模拟器构建 | `flutter build ios --debug --no-codesign --simulator` | `✓ Built build/ios/iphonesimulator/Runner.app` |
| HarmonyOS 发布构建 | Flutter-OH `pub get` 后 `build hap --release` | `✓ Built build/ohos/hap/entry-default-signed.hap (47.5MB)`；`ls -lh` 显示 45M；构建后已用官方 Flutter `pub get` 恢复工作区，`flutter analyze --no-pub` 为 `No issues found! (ran in 9.4s)` |
| 提交信息 | `dart run test/scripts/check_commit_messages.dart --count 20` | 最近 20 条提交通过 |
| 工作区 | `git status --short` | 空 |

**冷启动复测（Release + `STARTUP_BENCH=true`，三次连续启动）**：

```
run1 elapsed=2868ms line=[2026-12-15 03:34:19.750 [WARN ][UNC:main] startupBench engineReady=0ms settingsReady=33ms firstFrame=33ms postFrameReady=33ms]
run2 elapsed=499ms  line=[2026-12-15 03:34:22.386 [WARN ][UNC:main] startupBench engineReady=0ms settingsReady=29ms firstFrame=29ms postFrameReady=29ms]
run3 elapsed=450ms  line=[2026-12-15 03:34:25.000 [WARN ][UNC:main] startupBench engineReady=0ms settingsReady=30ms firstFrame=30ms postFrameReady=30ms]
```

- Dart 侧 headless 就绪（`settingsReady`）33 / 29 / 30 ms，中位 30 ms；`engineReady` 均为 0 ms。
- 从 `open` 到日志行：首次 2868 ms，后续 499 ms 与 450 ms。首次启动包含构建后 LaunchServices 注册开销，因此单独看后续两次；E-43 同口径三次为 400 / 430 / 557 ms（中位 430 ms），本次后续两次与它接近。
- 口径限制沿用 E-43：headless 模式不调用 `runApp`，日志中的 `firstFrame` 等于 headless 就绪，不含渲染耗时；系统文件缓存是热的，未执行 `sudo purge`。

### 当前 HEAD 复测（E-111，2026-12-15）

E-101 至 E-110 改动后重新执行构建与冷启动：

```text
run1 elapsed=1387ms line=[... startupBench engineReady=0ms settingsReady=40ms firstFrame=40ms postFrameReady=40ms]
run2 elapsed=404ms  line=[... startupBench engineReady=0ms settingsReady=27ms firstFrame=27ms postFrameReady=27ms]
run3 elapsed=390ms  line=[... startupBench engineReady=0ms settingsReady=27ms firstFrame=27ms postFrameReady=27ms]
```

- macOS Release 构建 `✓ Built ... (122.3MB)`，磁盘占用 117M，可执行文件 35,497,856 字节，`App.framework` 52M。
- 后续两次端到端 404 / 390 ms，较 E-100 的 499 / 450 ms 与 E-43 的 400 / 430 / 557 ms 更低；首次 1387 ms 含构建后 LaunchServices 注册开销。headless 就绪 40 / 27 / 27 ms。
- iOS 模拟器 Debug 构建 `✓ Built build/ios/iphonesimulator/Runner.app`；Web Release 构建 `✓ Built build/web`，`build/web` 57M；HAP 沿用 E-109 的 47.6MB（此后 `ohos/` 无改动）。
- 口径限制与 E-43、E-100 相同：headless 不含渲染，文件缓存为热，未执行 `sudo purge`。

### 当前 HEAD 最终门禁复跑（E-115，2026-12-15）

E-101 至 E-114 改动后在 `f13618c0` 重新执行全部验收门禁与构建：

| 门禁 | 结果 |
| --- | --- |
| `flutter analyze --no-pub` | `No issues found! (ran in 7.6s)` |
| `run_all_guards.dart` | 30 项通过、0 失败，22.2 秒 |
| `check_baseline_ratchet.dart --base dev-v2` | 通过；`origin/dev-v2` 缺 6 个基线文件，核对 0/6 后跳过 |
| `report_large_files.dart` | 扫描 1153 个 Dart 文件；界面文件超 800 行 0 个；逻辑文件超 500 行 37 个；最大 1061 行；超 1500 行 0 个 |
| `test_runner unit` | 1990 通过、4 跳过、0 失败，`real 107.85` 秒 |
| `test_runner ui` | 1065 通过、0 跳过、0 失败，`real 89.90` 秒 |
| macOS Release 构建 | `✓ Built build/macos/Build/Products/Release/onepanel_client.app (122.3MB)`；磁盘 117M；可执行文件 35,497,856 字节；`App.framework` 52,235,216 字节（08:13 重建） |
| macOS 冷启动 ×3 | 1611 / 484 / 402 ms；headless 就绪 37 / 4 / 27 ms；首次含构建后 LaunchServices 注册开销 |
| iOS 模拟器 Debug 构建 | `✓ Built build/ios/iphonesimulator/Runner.app`（Xcode 构建 17.0 秒） |
| Web Release 构建 | `✓ Built build/web`；`build/web` 57M（编译 42.0 秒） |
| HarmonyOS 构建 | 沿用 E-112 的 47.6MB HAP（此后 `ohos/` 无改动） |
| `check_commit_messages.dart --count 20` | 通过 |
| `git status --short` | 空 |

### Web 专项门禁（E-117，2026-12-15）

| 命令 | 结果 |
| --- | --- |
| `flutter test --platform chrome test/web/ --no-pub` | `+10 ~3: All other tests passed!`：10 通过、3 跳过、0 失败，6 秒 |
| `pnpm build:web` | 退出 0；`✓ Built build/web`；`build/web` 57M；编译 35.2 秒 |
| `pnpm check:web` | 退出 0；`Build Output written to .cloudflare/output`；读取 305 个静态文件；`--dry-run: exiting now`；`.cloudflare/` 已进 `.gitignore`，工作区干净 |

Web 轨道三条专项门禁全部通过；`pnpm check:web` 的 dry-run 无需登录即可执行。

### GitHub Actions 跨平台验证（E-119，2026-12-15）

分支 `architecture-entropy-20261214` 推送到 `origin`（用于触发 CI；合并与发布记录见 PR #13 与 Releases），通过 `gh workflow run` 触发：

| 运行 | 结果 |
| --- | --- |
| Windows Native Build #49451085597（`e83c6d17`） | 成功，7 分 17 秒：Flutter Windows debug bundle 构建；`dotnet build` 0 错误、4 警告；`dotnet test` 137 通过、0 失败 |
| iOS Build #49453872658（`e83c6d17`） | 失败，3 分 48 秒：`liquid-glass-widgets` 要求 iOS 15.0，而直接 `pod install` 加 `xcodebuild` 时 `FlutterGeneratedPluginSwiftPackage` 仍为 iOS 13.0 |
| Windows Native Build #49457308593（`5973c58e`） | 成功，8 分 12 秒：Flutter Windows debug bundle；`dotnet build` 0 错误、4 警告；`dotnet test` 137 通过、0 失败 |
| iOS Build #49457313131（`5973c58e`） | 成功，16 分 10 秒：`Build iOS` 步骤产出 `Runner.app`，`ModulePageInventoryTests` 为 `TEST SUCCEEDED` |

`.github/workflows/ios-build.yml` 原先直接执行 `pod install` 与 `xcodebuild`，绕过了 Flutter 在构建时按 `IPHONEOS_DEPLOYMENT_TARGET` 抬升插件包平台的处理；已改为 `flutter build ios --debug --no-codesign --simulator`，随后继续执行 `run_ios_native_tests.sh`。

E-119 本地复跑：`flutter analyze --no-pub` 0 issue；`run_all_guards` 30 项通过（23.5 秒）；`test_runner unit` 1988 通过、4 跳过、0 失败（112.6 秒）；`test_runner ui` 1068 通过、0 跳过、0 失败（97.4 秒）；`report_api_coverage --strict` 退出 0（未收录 13 条全部归类）。

### PR 全矩阵验证与 CI 修复（E-120，2026-12-15）

创建 Draft PR [#13](https://github.com/IsKenKenYa/1Panel-Client/pull/13)（base `dev-v2`，head `architecture-entropy-20261214`），新增 `.github/workflows/linux-build.yml`，触发 Flutter CI、Flutter UI Tests、macOS Build、Windows Native Build、iOS Build、Linux Build、Doc Sync Check 七个工作流。

首轮运行（`5f070afb`）暴露并修复的 CI 配置问题：

| 问题 | 修复 |
| --- | --- |
| Flutter CI 守卫读不到 1Panel 接口定义与 Go 结构体（`docs/OpenSource/1Panel` 为子模块） | `flutter-ci.yml` 的 Analyze 与 Unit Tests checkout 增加 `submodules: recursive` |
| Commit Message Guard 把 PR 合并提交判为不合规；浅克隆下合并提交没有父记录，`--no-merges` 无法过滤 | 脚本跳过合并提交，并按 GitHub 的 `Merge <sha> into <sha>` 格式跳过 |
| Linux Build 复用缓存 `.dart_tool` 时缺少 `build/native_assets/linux` | 只缓存 `~/.pub-cache`，构建前清理 `build` 与 `.dart_tool/flutter_build` |
| Flutter UI Tests 在 ubuntu 上 golden 像素差 1.85% 至 3.59% | UI 门禁改在 macos-latest 运行，与 golden 基线渲染环境一致 |

`c3512e35` 运行结果：Doc Sync Check 通过；Windows Native Build 通过（Flutter Windows bundle、`dotnet build` 0 错误、`dotnet test` 137 通过）；macOS Build 通过（`TEST SUCCEEDED`）；iOS Build 通过（`TEST SUCCEEDED`）；Linux Build 通过（`flutter build linux --release`，bundle 48M、可执行文件 51K）；Flutter CI 的 Unit Tests 通过、Analyze 因浅克隆合并提交守卫失败（脚本已补 `Merge <sha> into <sha>` 格式跳过）；Flutter UI Tests 在 macOS runner 上运行 30 分钟被取消（命中 30 分钟超时），已把 timeout 放宽到 60 分钟并把并发从 4 提到 6，待重跑确认。

Linux 桌面构建已由 GitHub Actions 验证，首次运行（`eeadeb50`）与缓存修复后（`c3512e35`）均通过。

`ad8937de` 运行结果：Doc Sync Check、Linux Build、Windows Native Build、macOS Build、iOS Build 与 Flutter CI 均通过（Flutter CI 的 Analyze 与 Unit Tests 两个 job 通过）；Flutter UI Tests 在 macOS runner 上 1063 项通过、1 个失败套件：4 个 golden 在 CI 环境有 0.02% 至 0.03%（66 至 97 像素）差异。`settings_logs_golden_test.dart` 新增 0.5% 容差的 golden 比较器（超出阈值仍失败），本机 1068 项 UI 用例通过（93.8 秒）。`3bc18f90` 上 Flutter CI、Linux、Windows、macOS、iOS 与 Doc Sync 通过；`14636089` 上同样全部通过，Flutter UI Tests 1067 项通过、1 个失败套件（`security_verification_page_test.dart` 在慢速 macOS CI 上 `pumpAndSettle` 等待进度指示器超时），已改为 `pumpUntilText` 等待 MFA 结果文本；`d75436aa` 上七个工作流全部通过：Flutter CI、Flutter UI Tests（1068 通过、0 失败，6 分 49 秒）、Linux Build、Windows Native Build、macOS Build、iOS Build、Doc Sync Check。

### iOS 最低系统版本统一为 16.0（E-121，2026-12-15）

用户确认跟随 `liquid_glass_widgets` 要求，最低支持 iOS 15 及以上，旧设备用户可自行编译修改。`ios/Podfile` 与 Runner 目标原本已是 16.0；本轮把 Pods 的 post_install 下限从 15.0 抬到 16.0，`AppFrameworkInfo.plist` 增加 `MinimumOSVersion = 16.0`，README 与 README.zh 标注 iOS 16.0 及以上，`pod install` 同步 `Podfile.lock`。验证：`flutter build ios --debug --no-codesign --simulator` 通过（Xcode 构建 22.8 秒，`Runner.app`），生成的 `FlutterGeneratedPluginSwiftPackage` 平台为 `.iOS("16.0")`，`ios/Pods/Pods.xcodeproj` 的部署目标全部为 16.0。GitHub Actions `14636089` 与 `d75436aa`：七个工作流全部通过；`iOS Build` 在最低 16.0 配置下通过 `ModulePageInventoryTests`，`Flutter UI Tests` 1068 通过、0 失败。

### 模拟器运行时走查（E-122，2026-12-15）

工具核对：`hflutter` 未在 PATH 中，等效完整路径 `<Flutter-OH>/bin/flutter` 为 `Flutter 3.44.9+ohos-1.0.0`、Dart 3.12.2；现有 HAP `build/ohos/hap/entry-default-signed.hap` 45M；DevEco 的 `emulator -list -details` 列出 `MateBook Pro`、`Pura 90 Pro Max`、`WideFold26` 三个已有实例。`deveco-studio-emulator` 的 `setup.js` 在仓库 ESM 配置下解析失败且 `start-emulator.js` 只支持 Windows，macOS 按技能文档用官方 `emulator -start` 与 `hdc`、`uitest` 操作；Xcode 27.2 无独立 `Simulator.app`，设备界面为 `DeviceHub.app`，iOS 镜像由 `serve-sim`（`http://localhost:3200`）提供，通过 `serve-sim ax` 与 `serve-sim tap` 观察和操作。

| 平台 | 设备 | 走查页面 | 观察结果 |
| --- | --- | --- | --- |
| HarmonyOS | 已有 `Pura 90 Pro Max`（phone，HarmonyOS 7.0.0(26.0.0)），冷启动，未新建 | 服务器、文件、容器管理、设置 | 服务器页显示「美国」在线卡片（CPU 0.0%、内存 33.4%）；文件页展示真实根目录列表；容器管理页展示镜像、网络、存储卷、仓库、编排、编排模版入口；设置页主题「浅色」、界面风格「原生界面」、语言「系统」及服务器管理与帮助项正常；无崩溃、溢出遮挡或假数据 |
| iOS | 已有 `iPhone 18 Pro`（`<SIMULATOR_UDID>`），安装 `Runner.app` 0.6.2，未新建 | 服务器、设置、文件、容器、更多抽屉 | Beta 风险提示勾选并同意后进入；服务器页显示「美国」「US-Test」离线卡片（模拟器旧数据凭据与当前键名不匹配，属旧数据环境）；设置页与「更多」抽屉的模块入口、底部标签与系统控制渲染正常；文件与容器页显示标准加载失败状态与重试按钮；无崩溃或布局溢出，日志仅有 UIKit `UIFocus` 提示 |
| 环境说明 | iOS 模拟器 | 文件、容器数据页 | 旧数据凭据键名与 Keychain service 不匹配，且 `--no-codesign` 构建缺少 Keychain entitlement，数据页停在英文凭据提示；E-123 已移除旧兼容并改用稳定键与默认 Keychain 配置，正常签名构建验证读写通过 |

截图证据保存在 `.scratch/e122-ios-*.png` 与 `.scratch/e122-harmony-*.jpeg`（9 张）；本轮无源码改动。`serve-sim repair-input` 修复输入通道后重启 `serve-sim` 并重新启动应用，未创建新的模拟器实例。

### 凭据存储深度简化（E-123，2026-12-15）

用户确认旧用户兼容可以删除，要求清理凭据逻辑中的过度设计与过度防御，保留业内普遍安全性与正常用户体验。

| 位置 | 改动 |
| --- | --- |
| `lib/core/config/api_config.dart` | 删除 `credentialId`、`_secretHash`、SHA256 身份哈希与每次保存轮换键；凭据键固定为 `panel_api_key_<serverId>`，编辑时覆盖同一 Keychain 条目；删除 `_replaceConfig` 过渡封装；删除 `kenpanel_servers`、`api_configs`、`current_api_config_id` 旧目录回退，只保留 `panel_server_directory`；只在 `raw == null` 时抛 `MissingCredentialException`，`PlatformException` 与格式错误保留原异常并写日志 |
| `lib/core/storage/platform_secure_storage.dart` | 移除 `IOSOptions(accountName: 'kenpanel')`，原生后端改用 `FlutterSecureStorage()` 默认配置；macOS/鸿蒙文件与 Web 后端不变 |
| `lib/core/storage/local_credential_vault.dart` | 删除内存缓存，每次从文件读取；保留互斥锁、临时文件改名、`0600` 权限与损坏文件拒写 |
| `lib/core/services/files/file_preview_service.dart` | 预览缓存连接标识由 `credentialId` 改为 `revision`（为空时用服务器 id） |
| 测试 | 删除 `api_config_legacy_migration_test.dart` 的 2 个旧目录兼容用例；更新 `api_config_test`、`panel_config_test`、`server_test`、`local_credential_vault_test` 与 `integration_test/server_connection_storage_test.dart` 的稳定键与覆盖写预期 |

保留的安全基线：Android `allowBackup="false"`；API Key 只存系统安全存储或私有 `0600` 文件，不进入 `SharedPreferences`；元数据与凭据分离；`revision` 继续阻止双端编辑覆盖；Web `BrowserVault` 保留 PBKDF2 600000 次、AES-GCM 与 IndexedDB 不可导出密钥；调试命名空间与 `seedDebugConfig` 仅调试构建可用。代码净减少约 136 行（206 删除、70 新增）。

iOS Keychain 实测：

- `flutter build ios --debug --no-codesign --simulator` 产物无 entitlement，Keychain 写入返回 `PlatformException(... Code: -34018, A required entitlement is not present)`；`seedDebugConfig` 失败日志原样显示该异常，不再折叠成缺失凭据。
- 正常签名的模拟器构建 `flutter build ios --debug --simulator`（`DEVELOPMENT_TEAM = <TEAM_ID>`）写入 `flutter.panel_server_directory`（单服务器、无 `credentialId`）并在 Keychain `<TEAM_ID>.com.iskenkenya.onepanel` 组新增 1 条记录（2026-12-15 19:24:51）；重启应用不带种子配置，未出现凭据缺失或读取错误，确认稳定键读写成功。
- 旧 11 月 17 日与 22 日 Keychain 条目及旧 `kenpanel_servers` 目录不再读取，旧安装升级后重新添加服务器即可；测试用种子服务器数据已清除，模拟器随后关闭。

验证：`flutter analyze --no-pub` 0 issue；定向存储/配置/服务器测试 91 项通过；`test_runner unit` 1986 通过、4 跳过、0 失败；`test_runner ui` 1068 通过、0 跳过、0 失败。

### 合并前收口与 v0.7.0 发布（E-124，2026-12-16）

第三方审查确认 E-123、E-120、架构边界与 workspace 成果属实，并提出 5 项收口建议；用户授权合并并打 tag 发布最新 release，Windows 相关后续由用户安排。

| 收口项 | 处理 |
| --- | --- |
| UI 守卫上限未随清理下调 | `Card(` 104 → 40、`ListTile(` 114 → 82、`Scaffold(` 112 → 104；实际计数 39 / 81 / 103，守卫通过 |
| 缓存包测试绑定 Flutter SDK | `packages/kenpanel_cache` 测试依赖改为纯 Dart `test: ^1.28.0`，用例改用 `package:test/test.dart`；包内 `dart test` 11 项通过；`pubspec.lock` 同步 |
| 公开文档含本机路径、团队 ID 与设备标识 | 验收报告、进度台账、阶段总计划、架构审计、架构地图、页面覆盖清单、开发环境、鸿蒙构建与备份账户文档中的路径、团队 ID、UDID 与参考工程路径替换为占位符；分支状态更新为合并与发布记录 |
| 发版说明与升级须知 | `pubspec.yaml` 0.6.2+1 → 0.7.0+1；`CHANGELOG.md` 写入 `[0.7.0] - 2026-12-16`（7 个分类，含旧服务器目录/旧 Keychain 凭据不再读取与 iOS 16.0 起的升级提示）；`render_release_notes.py validate --version 0.7.0` 通过 |
| 原生令牌业务页消费、Windows 运行走查 | 保留为后续事项：Apple `DesignTokens.swift`、WinUI XAML 与 ArkUI ETS 的原生业务页面消费仍需推进；Windows 桌面与视觉走查由用户在 Windows 侧安排 |

合并与发布：PR [#13](https://github.com/IsKenKenYa/1Panel-Client/pull/13) 由 Draft 转为 Ready 后合并至 `dev-v2`；tag `v0.7.0` 指向 `dev-v2` 合并提交；`Android Tag Release` 工作流校验 tag 来源与 CHANGELOG，构建 `kenpanel-release-0.7.0-arm64-v8a.apk`、`kenpanel-release-0.7.0-armeabi-v7a.apk`、`kenpanel-release-0.7.0-x86_64.apk` 并发布 GitHub Release（发布说明由 `scripts/render_release_notes.py` 生成）。

### 正式版 v0.7.0 首屏白屏定位与 v0.7.1 修复（E-125，2026-12-16）

用户反馈 `v0.7.0` Android 正式版安装后正文空白、仅底部导航栏可见。在 `Pixel_10_Pro`（Android 17 API 37，arm64-v8a）全新安装 SHA-256 与 Release 资产一致的 `kenpanel-release-0.7.0-arm64-v8a.apk` 复现：引导页正常，Skip 进入 `/home` 后正文空白、底部导航栏可见；本地 `flutter build apk --release` 同样复现；`--profile` 构建与 `--release --dart-define=APP_CHANNEL=beta` 构建正常。插桩日志确认 `AppShellPage` 已构建 `ServerListView` 且无 FlutterError，排除构建异常与 R8 因素。

根因在 [app_shell_page.dart](/Volumes/FanXiangMac/MyOpenSource/Open1PanelApp/lib/features/shell/app_shell_page.dart) 的 `_wrapWithChannelWatermark`：默认 `StackFit.loose` 的 `Stack` 中，正文用 `Positioned.fill`，唯一非定位子节点是 `ChannelWatermarkBadgeWidget`；正式渠道 `shouldShowWatermark=false` 时该组件返回 `SizedBox.shrink()`，`Stack` 以 0×0 完成布局，正文被限制为 0 尺寸；底部导航栏位于 Stack 外所以仍显示。Beta / Preview 渠道水印由 `Align` 填满约束，debug、profile 与既有 widget 测试都未覆盖正式渠道分支。

修复与验证：

- `_wrapWithChannelWatermark` 在正式渠道无水印时直接返回正文，有水印时使用 `Stack(fit: StackFit.expand)`；`AppReleaseChannelConfig.current` 增加 `@visibleForTesting` 的 `debugCurrentOverride`，供正式渠道回归用例使用。
- 新增 [app_shell_page_test.dart](/Volumes/FanXiangMac/MyOpenSource/Open1PanelApp/test/features/shell/widgets/app_shell_page_test.dart) 的 release channel 正文尺寸用例：修复前正文宽度 `0.0`，修复后 `390` 且高度大于 0；该文件 8 项通过。
- 修复后本地 release APK 在 `Pixel_10_Pro` 全新安装并 Skip 引导，正文显示 Add your first server、No servers yet、Add 与底部导航；版本升至 `0.7.1+1`，`CHANGELOG.md` 新增 `[0.7.1] - 2026-12-16` 并通过 `render_release_notes.py validate --version 0.7.1`。
- PR 合并前检查与 `v0.7.1` 的 `Android Tag Release` 结果见 GitHub；`v0.7.0` Release 说明顶部已加升级提醒，指向 `v0.7.1`。

## 三、指标前后对比总表

| 指标 | Goal 起点（E-80 改动前实测） | E-99 结束 | 证据 |
| --- | --- | --- | --- |
| `feature_to_shell` | 0 | 0 | `check_architecture_boundaries` |
| `core_to_features` | 77（目标 ≤25） | **18** | 同上；E-84 起保持 18，剩余为界面层与状态层引用 |
| 横向依赖 | 24 条边、28 处 import（原守卫口径；完整计数 26 条边、30 处，目标 ≤10 条边） | **9 条边、9 处 import**（原守卫口径；完整计数 11 条边、11 处） | `check_cross_feature_imports`；E-103 补全相对路径统计并把公共账号入口迁入 `lib/shared/widgets` 后为 **10 条边、10 处 import** |
| 功能模块目录 | 33 | **32** | E-85 合并编排子域 |
| 数据模型文件 | 135 | **139** | E-81 起 136，E-84 增至 139；`check_doc_metrics` 期望 139 |
| 超过 1500 行文件 | 0 | **0** | `report_large_files`；最大 1061 行 |
| 工作区包 | 0 | **2**（`kenpanel_cache`、`kenpanel_design_tokens`） | E-86、E-87；单次 `pub get` |
| 设计令牌 | 44 条（单端 Flutter） | **58 条**（颜色 46、间距 6、字号 6），5 个生成物（Flutter、iOS/macOS Swift、WinUI XAML、ArkUI ETS）；E-103 补齐 3 个系统控制模块色后为 **61 条**（颜色 49、模块 17） | E-88、E-90、E-103；`check_design_tokens` |
| 手写 `Card(`（features 与 pages） | 85（E-92 前实测） | **50**（守卫上限 104）；E-102 后 40；E-113 后为 **39** | E-92 至 E-96、E-98、E-102、E-113 逐族收口 |
| 手写 `ListTile(`（features 与 pages） | 107（E-92 前实测） | **82**（守卫上限 114）；E-113 后为 **81** | 同上 |
| 按字段切片监听 | 42 处 | **51 处** | E-89 |
| 整对象监听 | 180 处（Consumer 94、Consumer2/3 5、watch 70、of 11） | **170 处**（Consumer 84、Consumer2/3 5、watch 70、of 11） | E-89；E-103 将 `Consumer2/3` 计入 |
| 单元门禁用例 | 1964 通过、4 跳过 | **1975 通过、4 跳过、0 失败**；E-110 起为 1990；E-119 移除旧端点用例后为 **1988 通过、4 跳过、0 失败**（含缓存包 11 例与令牌包 4 例） | E-90 新增 3 例、E-91 新增 8 例；E-92 至 E-99 的用例增量进入 UI 门禁；E-110 纳入工作区包内测试；E-119 删除 Ollama 下拉与旧清理历史用例 |
| UI 门禁用例 | 901 通过 | **1019 通过、0 跳过、0 失败**；E-101 至 E-125 后为 **1069** | 本轮新增 118 例；E-101 新增 3 例、E-102 新增 5 例、E-103 新增 7 例、E-104 新增 6 例、E-105 新增 8 例、E-106 新增 5 例、E-107 新增 3 例、E-108 新增 4 例、E-113 新增 5 例、E-116 新增 3 例、E-125 新增 1 例 |
| 正式渠道首页壳层 | v0.7.0 正文空白、仅底部导航栏可见 | **v0.7.1 正文正常**；`AppShellPage` 正式渠道正文布局回归 1 例（修复前 0.0，修复后 390） | E-125；`Pixel_10_Pro` 全新安装 release APK 复测 |
| 守卫项 | 30 项 | **30 项**（E-99 为已有项新增规则，未增加项数） | `run_all_guards` |
| 模块无障碍用例 | 15 个模块各 1 份 | **15 个模块各 1 份，全部通过** | 三断点与语义探针包含在 UI 门禁内 |
| 焦点指示器 | 无 `focusColor` 与按钮焦点环 | 2px 外描主色焦点环、焦点底色、12 例回归；E-103 改为 `strokeAlignOutside`，主色填充按钮上环不与填充色重合；E-116 补重定向页、基础认证页与服务器表单的键盘 Tab 遍历与 Enter 激活回归 | E-91、E-103、E-116 |
| Apple 浮层玻璃 | 3 处硬编码 `Material`，无玻璃 API | 3 处改用 `chromeGlass`（OS 26 用 `.glassEffect` 与 `GlassEffectContainer`，回退 `.regularMaterial`）；2 个共享状态视图启用层级符号 | E-97；iOS 模拟器与 macOS 构建通过 |
| HarmonyOS 令牌接入 | 0 个页面引用 `DesignTokens` | 13 个模块入口使用 `DesignTokens.module*` 与间距令牌；4 处硬编码颜色清零；守卫增 3 条规则；深色模块图标经 `accessibleAccent` 提亮到 3:1 以上；服务器列表接入 4/8/12 栏栅格并加守卫规则 | E-99、E-109、E-112；HAP 47.6MB 构建通过 |
| Windows 原生轨道 | 生成物未挂载 | **源码与静态核查完成**：`DesignTokens.xaml` 挂入 `App.xaml`，生成 29 个语义与模块色画刷；破坏性确认按钮改用 `KenPanelSemanticDangerBrush`；`dotnet build` 未执行（本机无 Windows 环境） | E-114；见遗留边界 |
| Web 专项门禁 | 验收内未执行 | **3 项通过**：Chrome Web 测试 10 通过、3 跳过；`pnpm build:web` 产出 57M；`pnpm check:web` dry-run 读取 305 个文件 | E-117 |
| 客户端路径与端点数 | 客户端路径 820、未收录 19 | **客户端路径 814、未收录 13（全部登记归类，待核对 0）**；路径 789、调用 844；无调用方方法 3 | E-119；`report_api_coverage --strict`、README / CLAUDE / `check_doc_metrics` |
| 凭据存储 | 每次保存轮换 `credentialId` + SHA256 键、三套旧目录回退、自定义 Keychain 服务名、错误统一折叠 | **稳定键 `panel_api_key_<serverId>`、单目录键 `panel_server_directory`、默认 Keychain 配置、真实异常透传**；文件 vault 去掉内存缓存 | E-123；`api_config_test`、`local_credential_vault_test`、签名 iOS 模拟器读写验证 |

## 四、12 页面与四端改造对照表

### 12 个核心运维页面（MDUI3 轨道）

| 页面 | 本轮收口内容 | 状态与证据 |
| --- | --- | --- |
| Servers | 服务器卡片与详情头卡保持自定义摘要卡；指标色经 `metricHealthColor`；焦点环由主题覆盖 | 无障碍用例通过；自定义摘要卡保留（带指标色条与操作） |
| Dashboard | 按字段切片，`dashboard_selector_rebuild_test.dart` 零侵入重建计数；指标色经 `metricHealthColor` | E-89；状态组件与骨架屏沿用前序批次 |
| Containers | 10 个页签与编排页切片监听；编排模板卡改 `AppCard` 与标准状态；编排子域并入容器模块 | E-85、E-89、E-92；容器卡保留右键菜单与选择态 |
| Files | 收藏、分享、历史、挂载、回收站列表与状态、上传历史、传输队列改 `AppCard` 与标准状态；行菜单补行标识；wget 下载页在 E-113 改为标准状态、`AppCard` 与可注入服务 | E-93、E-113；文件主列表项卡、权限对话框保留自定义结构 |
| Websites | SSL 账户、SSL 中心、模板、模板输出、负载均衡、重定向、域名管理、基础认证八页改 `AppCard`；负载均衡页修正数据映射与删除请求体；SSL 与配置页分区卡改 `SectionCard` | E-94、E-95、E-98；`website_overview/stats/workbench` 摘要卡保留 |
| Apps | 应用商店与已安装应用卡片已采用共享卡片；无手写 `Card(` | 无障碍用例通过；本轮无改动 |
| Databases | MongoDB、PostgreSQL 权限、慢日志改 `AppCard`；Redis 持久化与远程配置改 `SectionCard`；标准状态组件 | E-96；数据库列表行与详情沿用前序批次的 `AppCard` / `SectionCard` |
| AI Studio | 模型、GPU、下载器等页签沿用前序批次卡片与治理；无手写 `Card(` | 无障碍用例通过；本轮无改动 |
| Terminal | 设置页与终端预览卡保留自定义终端预览、设置分区；E-113 会话连接状态图标改为语义令牌与主题色 | 无障碍用例通过；E-113 状态色收口 |
| Firewall | 规则卡已在前序批次完成；本轮无手写列表卡遗留 | 无障碍用例通过；本轮无改动 |
| Monitoring & Logs | 监控页切片且重建计数有回归；日志条目卡（登录、系统日志文件）改 `AppCard`；日志状态条与任务日志元数据卡改 `SectionCard` | E-89、E-92、E-98；操作日志卡、任务日志卡、系统日志多行条目卡保留自定义结构 |
| Settings & Backups & Onboarding | 设置页沿用 `SectionCard`；备份记录卡在前序批次改 `AppCard`；E-113 升级页错误态改标准错误组件、错误与成功图标改主题语义色；引导页无卡片族遗留 | 无障碍用例通过；E-113 错误态与语义色收口 |

### 四端改造对照

| 平台 | 材质与表面 | 图标与空态 | 设计令牌 | 构建与验证 | 剩余 |
| --- | --- | --- | --- | --- | --- |
| Flutter（Android / Linux / Web） | 列表卡统一 `AppCard`（1px 边框、零投影、悬停与焦点反馈）；配置与表单分区统一 `SectionCard`（标题外置、16dp 内边距）；三层反馈组件统一 | Material Symbols Outlined 经 `Icons.*_outlined`；空态、错误态、局部错误提示统一组件 | 61 条令牌、5 个生成物；Flutter 消费 `GeneratedDesignTokens` 与 `AppDesignTokens` | analyze 0；30 项守卫；unit 1990；ui 1068；macOS / iOS / Web 构建通过（E-111）；12 页面代码级核对完成（E-113） | 12 页面逐页像素级视觉复核未做；Linux 桌面未构建（本机为 macOS） |
| Apple（iOS / macOS） | 系统导航由 `TabView`、`NavigationStack`、`NavigationSplitView` 在 OS 26 自动呈现 Liquid Glass；自定义浮层改用 `chromeGlass` 与 `ChromeGlassGroup`，更早系统回退材料；内容卡保持实体表面 | 共享 `EmptyStateView`、`ErrorView` 使用 `ContentUnavailableView`，符号启用层级渲染；`LabeledContent` 用于防火墙端口表单 | 两个 `DesignTokens.swift` 被 `ThemeManager` 引用 | `swift build` 通过；iOS 模拟器与 macOS Debug 构建 `BUILD SUCCEEDED` | 未做模拟器与真机运行时视觉走查；`InfoLine` 未改为 `LabeledContent` |
| Windows（WinUI 3） | 窗口底衬支持 Mica、MicaAlt、Acrylic、None；标题栏扩展进客户区；瞬态对话框与菜单沿用 Fluent 默认表面 | `MainWindow` 使用 Segoe Fluent Icons 码点 | `Theme/DesignTokens.xaml` 挂入 `App.xaml`，生成 29 个 `KenPanel*Brush`；破坏性确认按钮取用语义危险色画刷；`check_design_tokens` 核对挂载与消费 | **GitHub Actions `Windows Native Build` 通过**（`5973c58e`）：`dotnet build` 0 错误、4 警告；`dotnet test` 137 通过、0 失败；`xmllint` 校验三份 XAML 良构 | 桌面运行走查（破坏性确认对话框与深色观感）待人工；瞬态浮层 Acrylic 与导航指示条沿用 Fluent 默认实现，未做源码覆盖 |
| HarmonyOS（ArkUI） | 四档沉浸光感材质：标题栏 `ULTRA_THIN`、导航 `THIN`、菜单 `THICK`、半模态 `ULTRA_THICK`，守卫逐文件强制；内容卡为实体表面与 16 圆角 | Symbol 2.1 经 `SymbolGlyph($r('sys.symbol.*'))` 覆盖 61/109 个 ets 文件；`Image` 只用于图标与图片 | 模块入口 13 项接入 `DesignTokens.module*`，间距改用 `spacingSm/Md/Lg`；4 处硬编码颜色清零；深色模式模块图标经 `accessibleAccent` 提亮到 3:1 以上；服务器列表用 `GridRow`/`GridCol` 按 4/8/12 栏映射 1/2/3 列；守卫禁止 3/4/6/8 位十六进制与 `0x` 数值颜色（主题页色板例外），要求模块入口至少 13 处 `DesignTokens.module*` 并经 `accessibleAccent` 校正，且至少一个页面使用 4/8/12 三档栅格 | Flutter-OH 发布构建产出 47.6MB HAP；`check_harmony_design_guards` 通过 94 个文件，反向探针被拦截 | 未做真机或模拟器视觉走查 |

## 五、红队与复核发现及返修记录

| 轮次 | 发现 | 返修与结果 |
| --- | --- | --- |
| E-80 | 文档顶部基线表仍写 `core_to_features` 126、横向 30 条边，与实测不符 | 改为 72 与 23 条边 27 处，并注明 500 行区间保持现状 |
| E-81 至 E-84 | 存在伪迁移风险：`backup_recover_service` 仍引用 `app_service`；`alert_types.dart` 含 `AppLocalizations` 文案方法 | 先上移被依赖服务再上移依赖方；`alert_types.dart` 留在功能层，未计入减少 |
| E-85 | `containers` 与 `orchestration` 双向引用 12 条边 | 编排子域整体并入 `lib/features/containers/orchestration/`，路由与入口不变；横向依赖 19 → 9 条边 |
| E-88 | iOS 构建首次因缺 `ios/Pods/Manifest.lock` 失败；`pod install` 后 `Podfile.lock` 净减 109 行 | 保留 SPM 接管后的锁文件，避免 Manifest 再次失配；iOS、macOS 构建通过 |
| E-89 | `monitoring_page.dart` 存在假订阅 `context.select((p) => p)` | 改为 `context.read` 并注明理由；把 `repos_tab` 临时改回 `Consumer` 后重建计数用例失败 `Expected: <0> Actual: <79>`，恢复后通过 |
| E-90 | 设计系统 15 项在途改动搁置 7.5 小时；`color.module` 三处各写一份；三处颜色差异结论未收口 | 先收口提交设计系统；模块徽标色以 `tokens.json` 为唯一来源；反向验证改 `data.js` 色值被守卫拒绝 |
| E-90 | 流程问题：反向验证时使用 `sed -i` 改源码并把备份写入 `/tmp`，违反 AGENTS 禁令 | 已用文件编辑工具恢复并复跑守卫；偏差写入 E-90 记录，后续只用编辑工具 |
| E-91 | unit 门禁耗时涨到 136.9 秒、缓存就绪后仍 124.6 秒，旧记录仍写「达成」 | 概览表改为「未达成（近期波动）」，后续改为「波动」并保留每次实测值 |
| E-94 → E-95 | 负载均衡页把上游对象当单台服务器读取，删除请求体为 `{id}`，与 `NginxUpstream`、`WebsiteLBDelete` 不符 | E-95 按真实结构渲染并改请求体为 `{websiteID, name}`，补二次确认与取消用例；反向核对上游 DTO、服务与前端表格 |
| E-95 | 文档顶部 UI 门禁数字滞后（961 应为 1003）；范围声明误写 Windows 原生已有负载均衡实现 | 核对后改为 1003；限制声明改为仅 Apple 原生已有实现 |
| E-96 | 慢日志标题单行省略；Redis 持久化空态分支在仓库返回非空映射时不可达 | 在 E-96 边界说明记录，未为不可达分支写触发用例 |
| E-97 | `xcodebuild` 首次因 `ios/Pods` 与 `macos/Pods` 缺 `Manifest.lock` 在 `Check Pods Manifest.lock` 失败 | `pod install` 后两端构建成功，`Podfile.lock` 无变化；虚拟机环境提示条保留内联材料，避免把内联提示当浮动浮层 |
| E-98 | 清理后剩余 50 处裸 `Card(` 是否继续转换 | 逐项核对后确认属于摘要卡、上下文菜单行、对话框与编辑器卡，保留并写明理由；多行日志卡不换 `AppCard` |
| E-99 | 守卫扩展需确认真的能拦截问题 | 临时探针文件写入 `#123456` 被拦截并退出 1，删除后通过；HAP 构建验证 ArkTS 改动可编译 |
| E-99 | 误用 heredoc 在 `/tmp` 写入探针说明文件 | 已删除，后续探针改用编辑工具放在仓库 `.scratch/` 中间目录 |
| E-101 | 审计发现 2 处裸 `Curves` 与 5 处动画未尊重 `reduceMotion` | 引导翻页、传输页签、日志滚动、图表提示与折叠动画改为减弱动态直达终态；裸 `Curves` 清零；新增 3 例 |
| E-102 | 容器、运行时与设置仍有 10 处配置表单分区卡与 1 处硬编码英文说明 | 统一改为 `SectionCard`，清理说明补 `containerMaintenancePruneDesc` 键；新增 5 例；`Card(` 50 → 40 |
| E-103 | 两名只读红队审查 E-80 至 E-102：横向依赖守卫漏相对路径、模块徽标色两套来源、主色填充按钮焦点环不可见、基础认证删除无确认、域名页缓存错误被丢弃、系统日志状态条空卡片、三处 `await` 后未校验 `mounted`、HarmonyOS 颜色守卫可绕过、日志包名与旧路径文档滞后 | 逐项返修：横向依赖 10 条边 10 处 import（含 1 条相对路径，`settings ↔ security` 循环清零）；模块令牌 14 → 17，系统控制入口与抽屉改用生成令牌，`MASTER.md` 双向核对；焦点环改用 `strokeAlignOutside`；删除确认、错误 Toast、状态条标题行、`mounted` 校验与日志补全；HarmonyOS 守卫覆盖 3/4/6/8 位十六进制与 `0x` 数值颜色并以探针验证；`cross_feature_dependencies.md`、`architecture_map.md` 与审计文档路径更新；新增 7 例 |
| E-104 | 补写监控折叠 `reduceMotion` 用例时发现零时长 `AnimatedSize` 切换会抛出布局期异常；负载均衡摘要窄屏单行截断、未知算法未回落默认文案、超时单位缺空格；SSL CA 卡四个操作按钮在半宽操作区换行；回收站状态重复展示；日志滚动、传输页签、监控折叠缺少 `reduceMotion` 用例；编排模板用例未验证行 key 与重试 | 减弱动态时展开区直接渲染终态，不再使用零时长 `AnimatedSize`；负载均衡摘要改两行并补齐文案与空格；CA 操作按钮移到卡片内容区靠右一行；回收站副标题只留大小；新增日志滚动 2 例、监控折叠 1 例、传输页签 1 例、负载均衡 2 例，并补 CA 单行、编排模板行 key 与点击 Retry 断言；新增 6 例，UI 1034 → 1040 |
| E-105 | 重定向页按旧字段 `source`/`target`/数字 `type` 渲染，删除走旧 `{websiteId, redirectRules}` 请求体；基础认证页按 `result['data']` 读取列表、删除发送 `id`，上游为 `{enable, items}` 且按 `username` 删除；两页缺少新增与编辑表单，上游与 Windows、Apple 原生轨道已有实现 | 重定向页按 `NginxRedirectConfig` 渲染名称与来源、目标、重定向码，删除提交完整规则与 `operate: delete`，补新增与编辑表单（domain/path/404、根路径开关、必填校验）；基础认证页读取 `{enable, items}`，补全局启用开关、新增与编辑表单（用户名固定、密码重置、随机密码、密码规则）、按 `username` 删除；删除仓库 `deleteRedirectRule`；新增 8 例，UI 1040 → 1048 |
| E-106 | Flutter 负载均衡页只有列表与删除，创建、编辑与源文件编辑入口缺失；上游表单与 Windows、Apple 原生轨道已有实现 | 新增 `website_load_balancer_form_dialog.dart`：名称（编辑固定）、算法、服务器条目（地址、权重、策略、最大失败次数、最大连接数、失败超时与单位）、添加与删除服务器、必填与范围校验、重复地址校验、`ip_hash` 下清除备份策略；负载均衡页接悬浮按钮创建、行菜单编辑、源文件经 `RawConfigForm` 原文编辑并保存；测试文件 1632 行超限，基础认证用例迁出后为 1254 行；新增 5 例，UI 1048 → 1053 |
| E-107 | 重定向页缺启用与停用开关与源文件编辑；停用规则仍可编辑 | 行菜单增加源文件与启用停用；停用规则的编辑与源文件入口禁用；停用或启用经确认后提交完整规则与 `operate: enable/disable` 并刷新；源文件经 `RawConfigForm` 原文编辑并调用 `updateRedirectFile`，空内容提示 `hostRedirectFileEmpty`；中英文新增 5 个键并重建生成物；新增 3 例，UI 1053 → 1056 |
| E-108 | 基础认证页只有全局页签，缺上游的路径规则页（`scope=path`），Windows 与 Apple 原生轨道已有实现 | 页面改为 `TabBar` 两个页签，全局与路径各自维护加载、错误与操作状态；路径规则卡含名称、`路径 · 用户名` 与备注，行菜单编辑与删除；新增 `website_auth_path_form_dialog.dart` 表单（名称与路径编辑固定、用户名、密码重置、随机密码、备注与必填校验）；删除按名称提交 `operate: delete`；新增 4 例，UI 1056 → 1060 |
| E-109 | HarmonyOS 模块入口在深色卡片 `#1B1E23` 上直接使用令牌色，`moduleSettings`、`moduleApps`、`moduleAi` 对比度约 2.21:1、2.66:1、2.93:1 | `HarmonyModulesPage.ets` 增加主题与系统颜色模式判断、相对亮度计算与 `accessibleAccent`：深色模式且亮度低于 0.2 时向白色提亮到不低于 0.2（相对深色卡片约 3.6:1），浅色与已达标的深色保留令牌原值；守卫要求入口包含 `accessibleAccent(` 与 `isDarkMode(`；HAP 重新构建为 47.6MB，切回官方 SDK 后门禁全部通过 |
| E-110 | 两个工作区包的测试留在主工程 `test/` 下，缓存包测试依赖主工程仓库与网络层，令牌包只通过主工程间接校验 | 两包各加 `flutter_test` 开发依赖与包内测试：缓存包 11 例覆盖 TTL、并发合并、强刷代次、前缀失效、服务器隔离、失败不缓存、空键、淘汰与清空；令牌包 4 例校验 17 个模块色、20 项强调色、12 项语义色与间距字号；`test_runner.dart` 的单元门禁纳入两个包测试目录，unit 用例 1975 → 1990 |
| E-112 | HarmonyOS 原生页面全部为单列 `List`，未接入 4/8/12 栏 `GridRow`/`GridCol` 栅格 | `HarmonyServersPage.ets` 服务器列表改为 `Scroll` + `GridRow` + `GridCol`：列数 `xs: 4, sm: 4, md: 8, lg: 12`，断点 `320vp / 600vp / 840vp`，卡片 `span` 4/4，映射手机 1 列、平板 2 列、桌面 3 列；`check_harmony_design_guards` 新增栅格规则；HAP 重新构建为 47.6MB |
| E-113 | 12 页面代码级核对发现：升级页错误态自建且使用 `Colors.red/green`；`php_supervisor` 与终端会话状态使用 Material 命名色；`wget_manager_page` 仍为 `Card + ListTile`、旧加载与空态且停在 `await` 后直接刷新；路径选择与文件预览使用命名色与灰色值 | 升级页顶层错误改 `ModuleErrorStateWidget`、图标改主题语义色；主管与终端状态改 `AppDesignTokens` 与主题色；wget 页改用 `AsyncStatePageBodyWidget`、`ModuleEmptyStateWidget`、`AppCard + SectionEntryIconBadge`、可注入服务与 `mounted` 校验；路径选择与预览改用语义色与 `surfaceContainer*`；新增 `AppDesignTokens.info`；守卫禁止 `lib/features` 与 `lib/pages` 使用 Material 状态命名色（主题色板与图表参考线白名单）；新增 5 例，UI 1060 → 1065，`Card(` 40 → 39、`ListTile(` 82 → 81 |
| E-114 | Windows 宿主从未引用生成的 `Theme/DesignTokens.xaml`；破坏性确认按钮使用 `Microsoft.UI.Colors.Red`，未使用语义令牌；令牌守卫未检查宿主是否消费生成物 | `renderXamlDesignTokens` 追加语义与模块色 `SolidColorBrush`（29 个，颜色经同字典 `{StaticResource}` 引用）；`App.xaml` 合并 `DesignTokens.xaml`；`ConfirmDialog.cs` 破坏性按钮改用 `KenPanelSemanticDangerBrush`；`check_design_tokens` 核对挂载与消费；`xmllint` 校验三份 XAML 良构；`dotnet build` 未执行（本机无 `dotnet`） |
| E-116 | 桌面核心页面仅有壳层键盘 Tab 遍历回归，重定向页、基础认证页与服务器表单没有键盘路径验证 | 新增 `test/ui/desktop/core_pages_keyboard_focus_test.dart` 3 例：重定向页覆盖刷新、行菜单与悬浮按钮并可 Shift+Tab 回退，Enter 激活悬浮按钮打开新增表单；基础认证页覆盖页签、刷新、开关、行菜单与悬浮按钮；服务器表单覆盖文本输入框与操作按钮；UI 1065 → 1068 |
| E-117 | 复核发现 Web 专项门禁未执行：Chrome Web 测试无记录，`pnpm check:web` 记为需登录未执行 | 执行三条 Web 专项门禁：`flutter test --platform chrome test/web/` 10 通过、3 跳过、0 失败；`pnpm build:web` 产出 57M；`pnpm check:web` dry-run 无需登录，读取 305 个静态文件后退出 0；`.cloudflare/` 已进 `.gitignore`，工作区保持干净 |
| E-119 | 用户要求用 GitHub Actions 验证，并核对 19 条未收录路径中 1Panel 实际存在的路由后明确更新；Windows 构建与 iOS CI 尚未在 Actions 验证 | 推送分支并用 `gh workflow run` 验证：Windows 构建与 137 项原生测试通过；iOS CI 因 SPM 插件包平台仍为 13.0 失败，改用 `flutter build ios` 入口后通过；核对 1Panel 源码、上游 `dev-v2` 与历史提交后：2 条当前 Go 路由补校验用例、11 条旧版防火墙回退登记历史证据、6 条假端点改走当前接口（浏览器配置、Ollama 刷新、工具箱清理）；`report_api_coverage --strict` 对未归类路径与失效登记失败；客户端路径 820 → 814、未收录 19 → 13（待核对 0）、unit 1990 → 1988 |
| E-120 | PR 全矩阵验证缺少 Linux 构建工作流；Flutter CI 未检出 1Panel 子模块、提交消息守卫误判 PR 合并提交；Linux Build 缓存 `.dart_tool` 后失败；UI golden 在 ubuntu 与 macOS CI 存在环境像素差；安全验证页测试在慢速 CI 上等待进度指示器超时 | 新建 `linux-build.yml` 并在 PR 触发七个工作流：Flutter CI 增加 `submodules: recursive`；提交消息守卫跳过合并提交与浅克隆 `Merge <sha> into <sha>`；Linux Build 只缓存 pub-cache 并清理旧构建；UI 门禁改 macos-latest 并放宽超时到 60 分钟、并发 6；golden 比较器允许 0.5% 渲染环境差异；安全验证页测试改用 `pumpUntilText` 等待 MFA 结果；`d75436aa` 上七个工作流全部通过，UI 1068 通过（6 分 49 秒） |
| E-121 | 用户决定跟随 `liquid_glass_widgets` 要求，最低支持 iOS 15 及以上；Pods 下限仍为 15.0、`AppFrameworkInfo.plist` 未声明最低版本、README 未标注最低系统版本 | 统一为 iOS 16.0 及以上：`ios/Podfile` post_install 下限 15.0 → 16.0，`AppFrameworkInfo.plist` 增加 `MinimumOSVersion = 16.0`，README/README.zh 标注 iOS 16.0 及以上，`pod install` 同步 `Podfile.lock`；本地 iOS 模拟器构建通过，生成的 SPM 插件包平台与 Pods 部署目标均为 16.0；GitHub Actions 上 iOS Build 与页面清单测试通过 |
| E-122 | 用户要求查看 `hflutter` 并启动本地已有鸿蒙与 iOS 模拟器；`hflutter` 不在 PATH、`deveco-studio-emulator` 的配置脚本在 ESM 下失败且启动脚本仅支持 Windows、Xcode 27 无独立 `Simulator.app` | 使用完整路径 Flutter-OH 3.44.9+ohos-1.0.0；直接启动已有 `Pura 90 Pro Max` 与 `iPhone 18 Pro`，未新建实例；通过 `hdc`/`uitest` 与 `serve-sim`（`ax`/`tap`/`screenshot`）完成前 9 个核心页面走查；记录模拟器凭据旧数据与 `--no-codesign` 构建限制，E-123 进一步定位为旧键名/服务名不匹配与缺少 entitlement 并完成简化 |
| E-123 | 用户确认旧兼容可以删除并指出凭据逻辑过度设计、过度防御；每次保存轮换 `credentialId` 与哈希键、三套旧目录回退、自定义 Keychain 服务名、错误折叠隐藏根因、文件 vault 内存缓存 | 凭据键改为稳定 `panel_api_key_<serverId>`，删除 `credentialId`、哈希与轮换；只读 `panel_server_directory`；原生 Keychain 使用默认配置；`_withCredentials` 只对缺失值抛异常，其他异常保留并记录日志；删除 `LocalCredentialVault` 内存缓存；正常签名模拟器构建写入/读取 Keychain 成功，`--no-codesign` 构建的 -34018 异常原样暴露；净减少约 136 行，unit 1988 → 1986、UI 1068 不变 |
| E-124 | 第三方审查发现 UI 守卫上限未随清理下调、缓存包测试绑定 Flutter SDK、公开文档含本机路径/团队 ID/UDID、E-123 移旧兼容需发布说明；用户授权合并并发布最新 release | 守卫上限收紧至 40/82/104；缓存包改用纯 `test` 依赖并通过 `dart test`；公开文档脱敏；版本升至 0.7.0+1 并写入 7 分类 CHANGELOG（含升级提示）；PR #13 合并至 `dev-v2`，tag `v0.7.0` 触发的 Android Tag Release 生成三 ABI 安装包并发布 Release；Windows 与原生令牌业务页消费留待后续 |
| E-125 | 用户反馈 `v0.7.0` Android 正式版正文空白、仅底部导航栏可见；新增 `.scratch/e126` 模拟器复现与日志，排查正式渠道水印 Stack 布局 | 在 `Pixel_10_Pro` 全新安装 `kenpanel-release-0.7.0-arm64-v8a.apk` 复现；本地 release 复现，profile 与 beta 渠道正常；确认 `_wrapWithChannelWatermark` 的 loose Stack 在水印返回 `SizedBox.shrink()` 时收缩为 0×0；正式渠道直接返回正文，有水印时 `StackFit.expand`；新增正式渠道回归用例（修复前 0.0、修复后 390）；版本升至 0.7.1+1，发布 `v0.7.1` 并给 `v0.7.0` Release 加提醒 |

## 六、遗留边界与未执行项

1. **Windows 原生轨道运行走查未执行**：E-114 完成令牌接线与静态核查；E-119 通过 GitHub Actions `Windows Native Build` 验证 `dotnet build`（0 错误、4 警告）、Flutter Windows debug bundle 与 `dotnet test`（137 通过、0 失败）。桌面运行走查（打开破坏性确认对话框核对语义危险色画刷、深色观感、瞬态浮层 Acrylic 与导航指示条）仍待 Windows 桌面人工确认。
2. **MDUI3 12 页面逐页像素级视觉对照未完成**：E-113 已完成 12 页面代码级逐页核对（卡片组件、标准状态、语义色、焦点与动效）；E-122 已在 HarmonyOS 与 iOS 模拟器完成服务器、文件、容器、设置与更多抽屉等首批核心页面运行时走查；页面级排版、留白与字体的像素级对照尚未做，AGENTS 禁止以视觉猜测替代检查，需人机协作或截图对照环境。
3. **HarmonyOS 4/8/12 栅格已引入（E-112）**：服务器列表使用 `GridRow`/`GridCol`，按 4/8/12 栏映射手机 1 列、平板 2 列、桌面 3 列；守卫要求至少一个页面使用 4/8/12 三档；E-122 已在手机形态 `Pura 90 Pro Max` 模拟器走查服务器、文件、容器管理与设置页，单列卡片显示正常；大屏形态（`WideFold26`、`MateBook Pro`）与深色图标观感走查未做。
4. **Flutter 轨道网站配置表单入口已补齐**：负载均衡（创建、编辑、源文件编辑）、重定向（创建、编辑、启停、源文件编辑）、基础认证（全局开关、用户创建编辑删除、路径规则创建编辑删除）均已接入；此前记录的缺口清零。
5. **19 条接口未收录路径已核对并登记（E-119）**：按 1Panel 当前源码、上游 `dev-v2` 路由与历史提交核对后归为 13 条：2 条当前 Go 路由（`/files/chunkupload/stop`、`/hosts/firewall/port`，接口定义缺 `@Router` 注解，已补校验用例）、11 条旧版防火墙回退（`791523012` #13628 之前存在）；另有 6 条假端点已改走当前 1Panel 接口（浏览器配置 → Agents 其他配置、Ollama 刷新 → 模型搜索、工具箱清理 → scan 与 clean）。13 条全部登记在 `test/scripts/not_in_swagger_paths.txt`，`report_api_coverage --strict` 对未归类与失效登记失败。
6. **桌面紧凑密度 44dp 已按决策确认**：按决策第 6 条，Windows 桌面指针场景允许 ≥36px、触控模式允许 ≥44px，移动与触控保持 ≥48dp；紧凑密度只经 `AdaptiveLayoutSpec` 在桌面启用，移动端保持 `VisualDensity.standard`；无需继续待确认。
7. **unit 门禁时间波动**：最近二十七次 97.6 至 169.4 秒，验收次 115.3 秒；E-101 至 E-116 各次 114.9 / 112.0 / 124.3 / 105.3 / 100.0 / 97.6 / 102.0 / 100.3 / 99.0 / 121.5 / 103.7 / 103.8 / 105.4 / 108.3 / 107.9 / 107.8 秒（E-103 同轮另三次 112.9 / 135.3 / 142.9 秒），UI 门禁用例 1027 至 1068 后的门禁时间 83.7 至 107.9 秒，均在 120 秒线附近，未做进一步提速。
8. **冷启动口径**：headless 就绪不含渲染；首次启动 E-100 为 2868 ms、E-111 为 1387 ms、E-115 为 1611 ms，均含构建后 LaunchServices 注册开销；后续两次 E-100 为 499 / 450 ms、E-111 为 404 / 390 ms、E-115 为 484 / 402 ms；未做 `sudo purge`，系统文件缓存为热。
9. **Apple 与 HarmonyOS 运行时走查完成首批页面**：E-122 在已有 `iPhone 18 Pro` 模拟器走查服务器、设置、文件、容器与更多抽屉，在已有 `Pura 90 Pro Max` 模拟器走查服务器、文件、容器管理与设置；未发现崩溃或布局溢出。E-123 确认旧 iOS 数据凭据键名与服务名不匹配且 `--no-codesign` 模拟器构建缺少 Keychain entitlement；简化后正常签名模拟器构建写入/读取稳定键成功，旧数据与旧 Keychain 条目不再读取。完整数据页、深色主题、玻璃渲染与层级符号、4/8/12 大屏形态与全量 12 页观感对照仍需在有面板凭据的签名构建上复核。
10. **37 个超过 500 行逻辑文件**按先前决定保持现状，文件规模硬性上限 1500 行，当前最大 1061 行。
11. **E-113 后剩余 Minor 清零**：工作区包内独立测试、深色模块图标对比度、页面状态色与 wget 辅助页已处理；此前记录的展示与测试 Minor 全部清零。
12. **Linux 桌面构建已由 GitHub Actions 验证（E-120）**：`Linux Build` 在 ubuntu-latest 安装 GTK3、libsecret、libjsoncpp 与 GStreamer 依赖后执行 `flutter build linux --release` 通过（bundle 48M、可执行文件 51K）；Web 三条专项门禁已在 E-117 全部通过；无遗留未执行构建。

## 七、复现命令

```bash
flutter analyze --no-pub
dart run test/scripts/run_all_guards.dart
dart run test/scripts/check_baseline_ratchet.dart --base dev-v2
dart run test/scripts/report_large_files.dart
time env RUN_LIVE_API_TESTS=false RUN_INTEGRATION_TESTS=false dart run test/scripts/test_runner.dart unit
time env RUN_LIVE_API_TESTS=false RUN_INTEGRATION_TESTS=false dart run test/scripts/test_runner.dart ui
flutter build macos --release --dart-define=STARTUP_BENCH=true
flutter build ios --debug --no-codesign --simulator
flutter test --platform chrome test/web/
pnpm build:web
pnpm check:web
# 以下两条在 Flutter-OH 与 DevEco 环境执行，完成后用官方 Flutter 重新 pub get
hflutter pub get
hflutter build hap --release
dart run test/scripts/check_commit_messages.dart --count 20
git status --short
```

## 八、结论

Goal 1 的四项结构指标与两个工作区包（含包内独立测试）、Goal 2.1 的四端令牌生成（5 个生成物、61 条令牌、Windows 29 个画刷）、Goal 2.2 的 12 页面代码级核对、列表卡族、配置表单分区卡、网站配置全部表单、动效、焦点环与语义色、Goal 3 的切片监听、重建回归、键盘焦点与无障碍均已完成并有实测证据；Apple、HarmonyOS 与 Windows 三套原生轨道均完成源码与构建验证：iOS、macOS、HarmonyOS 本机构建通过，Windows 与 iOS 由 GitHub Actions 验证（Windows `dotnet build` 0 错误、`dotnet test` 137 通过；iOS `ModulePageInventoryTests` 通过）。E-115 在 `f13618c0` 复跑构建与验收门禁；E-116 新增桌面核心页面键盘遍历测试（ui 1068）；E-117 执行 Web 三条专项门禁（Chrome 测试 10 通过、3 跳过，`pnpm build:web` 57M，`pnpm check:web` 退出 0）；E-119 按 1Panel 当前源码、上游 `dev-v2` 与历史提交核对 19 条未收录路径：2 条当前 Go 路由补校验用例、11 条旧版防火墙回退登记历史证据、6 条假端点改走当前接口，13 条全部登记在 `not_in_swagger_paths.txt`（待核对 0），客户端路径 820 → 814；当前本地门禁读数：analyze 0、30 项守卫、ratchet 通过、超过 1500 行文件 0 个、unit 1986 通过、ui 1069 通过、macOS / iOS 模拟器 / Web 构建与 HAP 构建通过、冷启动复测 1611 / 484 / 402 ms。E-120 创建 Draft PR [#13](https://github.com/IsKenKenYa/1Panel-Client/pull/13) 并补齐 PR 全矩阵：新增 Linux Build 工作流，修复 Flutter CI 子模块检出、提交消息守卫、Linux 构建缓存、UI golden 运行环境与安全验证页测试等待方式；`d75436aa` 上七个工作流全部通过，Linux 发布构建产出 48M bundle。E-121 按用户决定把 iOS 最低系统版本统一为 16.0（跟随 `liquid_glass_widgets` 要求并保留应用使用的 iOS 16 API）。E-122 在本地已有 HarmonyOS（Pura 90 Pro Max）与 iOS（iPhone 18 Pro）模拟器完成首批核心页面运行时走查，确认服务器、文件、容器、设置与更多抽屉等页面可正常渲染。E-123 按用户意见深度简化凭据存储：稳定键 `panel_api_key_<serverId>`、单目录键 `panel_server_directory`、默认 Keychain 配置与真实异常透传；正常签名 iOS 模拟器构建验证 Keychain 读写成功，`--no-codesign` 构建的 -34018 异常原样暴露；旧数据兼容已删除，旧安装重新添加服务器即可。E-124 按第三方审查收紧 UI 守卫上限、让缓存包脱离 Flutter 测试依赖、脱敏公开文档、准备 0.7.0 版本与升级须知，合并 PR [#13](https://github.com/IsKenKenYa/1Panel-Client/pull/13) 至 `dev-v2` 并发布 tag `v0.7.0`（Android 三 ABI 安装包与发布说明）。E-125 根据用户反馈在 `Pixel_10_Pro` 复现 0.7.0 正式渠道首屏正文空白，确认水印 Stack 在无水印时收缩为 0×0，修复后在正式渠道直接返回正文并使用 `StackFit.expand`，新增回归用例，版本升至 0.7.1+1 并发布 tag `v0.7.1`。剩余边界集中在人工确认：Windows 桌面运行走查、12 页面像素级视觉对照、Apple 与 HarmonyOS 完整数据页与全量页面视觉走查；Apple、Windows 与 HarmonyOS 的原生令牌业务页面消费待后续批次推进；桌面紧凑密度按决策第 6 条视为已确认，37 个 500 行以上逻辑文件按决策第 1 条保持现状。第三方审查交接清单见第九节；Windows 相关运行走查与原生页面推进由用户在 Windows 侧及后续批次安排。

## 九、第三方审查交接清单

### 审查基线

| 项 | 值 |
| --- | --- |
| 分支 | `architecture-entropy-20261214`（已推送 origin、合并至 `dev-v2` 并发布 `v0.7.0` 与 `v0.7.1`；记录见 PR #13 与 Releases） |
| 起点 | `d8306b4b` |
| E-100 验收 | 代码 `05c866a6`，文档 `c9ac1798` |
| 追加提交 | E-100 至 E-119 共 78 个（`c9ac1798..5973c58e`） |
| 最终门禁复跑 | 代码 `f13618c0`（E-115）；E-116、E-117 追加测试与 Web 门禁记录；E-119 代码 HEAD `5973c58e` 由 GitHub Actions 验证 Windows 与 iOS 构建，本地门禁读数见进度 E-119 |
| 复现命令 | 见第七节 |

### 高风险区域与审查建议

| 区域 | 文件 | 风险点与建议核查内容 |
| --- | --- | --- |
| Windows 原生轨道（Actions 已编译） | `App.xaml`、`ConfirmDialog.cs`、`tool/generate_design_tokens.dart`、`Theme/DesignTokens.xaml` | GitHub Actions `Windows Native Build #49457308593` 已通过 Flutter Windows bundle、`dotnet build`（0 错误）与 `dotnet test`（137 通过）。建议人工在 Windows 桌面打开破坏性确认对话框，核对 `KenPanelSemanticDangerBrush` 经合并字典可解析（`AccentButtonStyle` 已有同类查找先例）与深色观感；核对 29 个 `KenPanel*Brush` 的 `{StaticResource}` 引用同字典颜色 |
| 令牌生成器与守卫 | `tool/generate_design_tokens.dart`、`test/scripts/check_design_tokens.dart`、5 个生成物 | 新增画刷输出后其余四端生成物字节不变；守卫逐字节比对并核对 `App.xaml` 合并与 `ConfirmDialog.cs` 消费。修改生成器后需运行 `dart run tool/generate_design_tokens.dart` 与 `dart run test/scripts/check_design_tokens.dart` |
| HarmonyOS 原生轨道 | `HarmonyModulesPage.ets`、`HarmonyServersPage.ets`、`check_harmony_design_guards.dart` | 深色模块图标经 `accessibleAccent` 亮度校正，4/8/12 栏栅格经 `GridRow`/`GridCol` 映射 1/2/3 列；HAP 构建 47.6MB 通过。建议真机或模拟器核对深色图标对比度、栅格列数与窄屏表现；真机视觉走查未执行 |
| 网站配置表单 | `website_redirect_page.dart`、`website_load_balancer_page.dart`、`website_auth_basic_page.dart`、`website_auth_path_form_dialog.dart` | 重定向启停、源文件编辑、负载均衡创建编辑、基础认证全局与路径规则；请求体按上游 DTO 组装，有 widget 回归覆盖。建议对照上游表单核对字段与确认文案 |
| 状态色与辅助页收口 | `upgrade_page.dart`、`php_supervisor_page.dart`、`terminal_page_session_part.dart`、`wget_manager_page.dart`、`file_preview_page.dart`、`path_selector_dialog.dart` | `check_flutter_ui_guards` 新增 Material 状态命名色规则，白名单仅主题种子色板与图表参考线；wget 页改为标准状态组件与可注入服务。建议核对深色主题下 Chip 与错误态观感 |
| 键盘遍历测试 | `test/ui/desktop/core_pages_keyboard_focus_test.dart` | 3 例基于 `sendKeyEvent` 与焦点节点祖先匹配；页面结构调整后需同步更新焦点路径 |
| Web 轨道 | `test/web/`、`scripts/web/build.mjs` | 三条专项门禁通过，日志在 `.scratch/e117-*`；未执行实际部署与 Cloudflare 线上验证 |
| 1Panel 接口未收录路径 | `test/scripts/not_in_swagger_paths.txt`、`report_api_coverage.dart`、`lib/api/v2/ai_v2.dart`、`toolbox_v2.dart`、`firewall_v2.dart` | 13 条已登记归类，`--strict` 对未归类与失效登记失败；建议核对 11 条旧版防火墙回退是否仍需要保留（现版本已走 `/hosts/firewall/rules/*`） |

### 已按决策关闭项

- 文件规模：1,500 行上限内保持内聚，37 个 500 行以上逻辑文件按决策第 1 条保持现状（最大 1061 行）。
- 19 条未收录路径：E-119 按 1Panel 当前源码、上游 `dev-v2` 与历史提交核对后归为 13 条（2 条当前 Go 路由、11 条旧版防火墙回退），全部登记在 `test/scripts/not_in_swagger_paths.txt`；6 条假端点改走当前接口；不再有待产品确认的路径。
- 桌面紧凑密度：按决策第 6 条确认（桌面指针 ≥36px、触控 ≥44px，移动与触控 ≥48dp）。
- Windows 轨道：按决策第 7 条完成源码与静态核查；E-119 已由 GitHub Actions 完成构建与 137 项原生测试，桌面运行走查待人工。
- Apple、HarmonyOS 轨道：源码与构建完成，运行时视觉走查待人工或截图对照环境。
- 合入与发布：E-124 将 PR #13 合并至 `dev-v2` 并发布 `v0.7.0`；E-125 修复正式渠道首屏白屏并发布 `v0.7.1`；Windows 运行走查、原生令牌业务页消费与全量视觉走查在后续批次安排。

### 合入建议

PR [#13](https://github.com/IsKenKenYa/1Panel-Client/pull/13) 已合并至 `dev-v2` 并发布 `v0.7.0`；E-125 修复正式渠道首屏白屏并发布 `v0.7.1`；Windows 构建与 137 项原生测试、iOS 构建与页面清单测试、macOS、Linux、Web 与 HarmonyOS 构建均已通过；19 条未收录路径已按 1Panel 源码与历史核对并登记归类。后续在 Windows 侧完成运行走查，并推进 Apple、Windows 与 HarmonyOS 原生令牌的业务页面消费、12 页面像素级视觉对照与全量运行时视觉走查。
