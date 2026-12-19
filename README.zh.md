<p align="center">
  <img src="assets/branding/app_icon_master.png" alt="KenPanel Logo" width="120" />
</p>

<h1 align="center">KenPanel</h1>

<p align="center">
  <a href="https://github.com/IsKenKenYa/1Panel-Client/releases"><img src="https://img.shields.io/badge/version-0.6.2%2B1-blue.svg" alt="版本" /></a>
  <a href="https://github.com/IsKenKenYa/1Panel-Client/blob/dev-v2/LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-green.svg" alt="许可" /></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.44.9-02569B?logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.12.2-0175C2?logo=dart&logoColor=white" alt="Dart" /></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Android-API%2024%2B-3DDC84?logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/iOS-Supported-000000?logo=apple&logoColor=white" alt="iOS" />
  <img src="https://img.shields.io/badge/SwiftUI-Native-FA7343?logo=swift&logoColor=white" alt="SwiftUI" />
  <img src="https://img.shields.io/badge/HarmonyOS-Flutter--OH-0A59F7" alt="HarmonyOS" />
  <img src="https://img.shields.io/badge/macOS-Native-000000?logo=apple&logoColor=white" alt="macOS" />
  <img src="https://img.shields.io/badge/Windows-Fluent-0078D6?logo=windows&logoColor=white" alt="Windows" />
  <img src="https://img.shields.io/badge/Linux-MDUI3-FCC624?logo=linux&logoColor=black" alt="Linux" />
  <img src="https://img.shields.io/badge/Web-Flutter%20Web-4285F4?logo=googlechrome&logoColor=white" alt="Web" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/panels-1Panel%20%7C%20DPanel-6C5CE7" alt="支持面板：1Panel、DPanel" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/%E7%AE%97%E5%8A%9B%E8%B5%9E%E5%8A%A9-%E5%A4%A9%E6%8A%80%E8%B0%B7%EF%BC%88%E7%A6%8F%E5%B7%9E%EF%BC%89%E7%A7%91%E6%8A%80%E6%9C%89%E9%99%90%E5%85%AC%E5%8F%B8-6C5CE7?labelColor=1F2937" alt="算力赞助：天技谷（福州）科技有限公司">
</p>

<p align="center">面向主流 Linux 运维面板（1Panel、DPanel 与社区适配器）的第三方跨平台客户端。</p>

<p align="center">
  <strong>中文</strong> | <a href="README.md">English</a>
</p>

> KenPanel 是独立的第三方客户端，与 1Panel、DPanel 等面板的官方团队无隶属关系，也未获得其认可或赞助。
> 面板名称仅用于说明兼容范围。

---

## 它是什么

- 面向 1Panel、DPanel 等主流面板用户的客户端，把常用运维操作集中到手机、桌面与浏览器
- 以多服务器切换、状态查看和常用入口为核心体验
- 在统一界面里适配不同面板，减少在多个 Web 面板之间来回切换

## 适合谁

- 需要统一管理多台 1Panel、DPanel 等面板服务器的用户
- 希望随时查看服务器状态并快速进入常用模块的运维用户
- 愿意体验客户端新交互并提供反馈的早期使用者

## 支持的面板

| 面板 | 适配状态 | 能力范围 |
| --- | --- | --- |
| 1Panel | 完整适配 | V2 API 全量覆盖：仪表板、容器、文件、网站、应用、数据库、AI、防火墙、备份、计划任务等 58 个 V2 API 模块 |
| DPanel | 基础适配 | 面板概览与容器工作区：容器、镜像、网络、存储卷、Compose |

面板适配通过 `lib/data/panels/` 下的适配器注册接入；新增面板时实现 `PanelAdapter` 并在 `PanelRegistry` 注册即可。连接前请确认面板已开放客户端所需的接口。

### 1Panel 版本兼容范围

| KenPanel 版本 | 对应 1Panel 版本 | 状态 | 说明 |
| --- | --- | --- | --- |
| `v0.7.2` | `1Panel v2.5.1`（`806de6307`） | 已发布基线 | 对应 `1Panel v2.5.1` OpenAPI（822 条端点记录、810 个去重路径、58 个 tag） |
| 下一版本（`dev-v2` / `Unreleased`） | `1Panel v2.6.1`（`6a889e606`） | 开发中 | 适配 `1Panel v2.6.1`（830 条 OpenAPI 记录、818 个路径、59 个 tag，另含 23 条尚未写入 `swagger.json` 的源码路由）与四端原生界面补齐 |

## 你可以做什么

本客户端对 1Panel 与 DPanel 提供分层适配，能力范围随面板类型不同。

### 1Panel（完整适配）

1Panel 适配覆盖 **58 个 V2 API 模块、789 个不同 API 路径**。

#### 核心管理（8 个主模块）
- **仪表板**: 实时系统监控，包含 CPU、内存、磁盘和网络 I/O 指标
- **文件管理**: 完整的文件操作，包括浏览、编辑、上传/下载、回收站、传输管理器、收藏夹和挂载点
- **容器管理**: 完整的 Docker 生命周期管理，包含容器、镜像、Compose 编排、网络和卷
- **应用管理**: 应用商店集成，支持安装、更新和生命周期管理
- **网站管理**: 完整的网站操作，包括 SSL 证书、域名管理、路由规则和配置中心
- **AI 管理**: Ollama 模型管理、AI 代理配置、GPU 监控和域名绑定
- **数据库管理**: 完整支持 MySQL/MariaDB、PostgreSQL 和 Redis，包含备份和用户管理
- **设置**: 系统配置、安全设置、快照和面板更新

#### 高级运维（14 个扩展模块）
- **防火墙管理**: 规则、IP 白名单和端口管理
- **备份与恢复**: 备份账户、记录和完整的恢复操作
- **定时任务管理**: 计划任务，包含执行历史和日志
- **运行时管理**: PHP 扩展/配置、Node 模块/脚本和 Supervisor 进程管理
- **SSH 管理**: SSH 设置、证书、日志和会话管理
- **进程管理**: 系统进程监控和控制
- **主机管理**: 主机资产和系统信息
- **命令管理**: 命令执行和历史记录
- **脚本库**: 脚本管理和执行
- **日志中心**: 系统日志和任务日志查看
- **工具箱**: 设备管理、磁盘操作、ClamAV、Fail2ban 和 FTP
- **OpenResty**: 配置管理和源码编辑
- **监控**: 实时指标和图表可视化
- **终端**: SSH 终端访问

### DPanel（基础适配）

DPanel 适配覆盖面板概览与容器工作区：

- **面板概览**: 面板版本与 Lite/Standard 形态、系统信息、Docker 版本、容器与镜像数量、CPU 与内存
- **容器**: 列表、启停、暂停与恢复、重启、详情查看
- **镜像、网络、存储卷与 Compose**: 分区列表与基础信息
- **账号登录**: 用户名与密码，可选安全入口与 TOTP 二次验证

## 跨面板能力

- 多服务器切换与管理，按面板类型区分连接方式
- 统一日志系统，具备隐私保护（自动 IP 脱敏）
- 完整国际化（中文/英文）
- 手机、平板、桌面与浏览器自适应界面
- 1Panel 使用 API Key + HMAC-SHA256 签名认证，DPanel 使用账号会话登录
- 1Panel 面板账号会话、MFA 与 Passkey 管理

## 第一次使用

### 1Panel：开启 API 配置

在使用 1Panel 面板前，您**必须**在面板中开启 API 访问权限：

1. **开启 API 及获取密钥**：登录 1Panel Web 面板。进入左侧菜单 **面板设置** -> **API 接口**。打开“API 接口”开关并确认，复制下方的 **API Key**。
2. **配置 IP 白名单**：在同一个 API 接口设置页面，必须配置“允许的 IP”。如果您使用手机等移动网络（IP 会频繁变动），请填写 `0.0.0.0/0` 以允许所有 IP 访问。如果您有固定公网 IP 或 VPN，请填写具体的固定 IP 地址。
3. **安装客户端**：在您的设备上安装 KenPanel。
4. **添加服务器**：打开客户端，点击添加服务器，选择 1Panel 面板类型，输入服务器地址（例如 `https://panel.example.com:port`）以及刚才复制的 **API Key**。
5. **连接**：测试连接并保存。

客户端使用 HMAC-SHA256 对 API Key 与时间戳签名，API Key 不会出现在请求 URL 中。

### DPanel：使用账号登录

1. **安装客户端**：在您的设备上安装 KenPanel。
2. **添加服务器**：打开客户端，点击添加服务器，选择 DPanel 面板类型。
3. **填写地址**：输入 DPanel 面板地址。
4. **填写账号**：输入用户名与密码；面板配置了安全入口或 TOTP 二次验证时，一并填写对应内容。
5. **连接**：测试连接并保存。

## 发布渠道

- `debug-*` 标签：内部调试安装包，用于开发与回归验证。
- `beta-*` 标签：公开测试安装包，用于收集反馈。
- `pre-release-*` 标签：正式发布前的候选安装包。
- `v*` 标签：稳定版本发布。
- 所有标签均从 `dev-v2` 分支创建。
- 每个标签发布 `arm64-v8a`、`armeabi-v7a`、`x86_64` 三个按 ABI 分离的 `kenpanel-*` 安装包，发布正文由 CHANGELOG 自动生成。
- Android 支持应用内检查更新，按设备 ABI 下载安装包并在 SHA-256 校验后打开系统安装器；自动检查可在「软件更新」中关闭，也可开启仅 Wi-Fi 下载。
- iOS、macOS、Windows、Linux、Web 与 HarmonyOS 检查更新后打开 Releases 页面下载。
- 官方反馈渠道为 GitHub Issues：
  - [Issues](https://github.com/IsKenKenYa/1Panel-Client/issues)

## 近期更新

### 0.6.2

- 修复 Android 正式版启动崩溃：为 `RoomDatabase`、`Worker`、`InputMerger` 与 `VersionedParcelable` 补充 R8 反射构造函数保留规则。
- 启用 `v1`、`v2` 与 `v3` APK 签名，兼容荣耀 MagicOS 与第三方安装器的证书校验。

### 0.6.1

- 新增 DPanel 多面板适配与多面板引导体验。
- 支持运行期在 MDUI3 与液态玻璃渲染模式之间切换。
- 补齐 V2 系统日志与任务日志接口，新增应用图标磁盘缓存。
- Android 构建迁移到 Kotlin DSL，升级 Gradle、AGP 与 Kotlin 版本。

完整更新日志见 [CHANGELOG.md](CHANGELOG.md)。

## 🛠️ 技术方案

- **框架**: Flutter 3.44.9 + MDUI3（Android、Linux、Web）；Apple 与 Windows 提供 SwiftUI / Fluent 原生轨道；HarmonyOS 使用 Flutter-OH 3.44.9+ohos-1.0.0
- **网络**: Dio HTTP 客户端，统一重试、错误处理与日志
- **面板适配**: `PanelRegistry` / `PanelAdapter`；1Panel 使用 HMAC-SHA256 API Key，DPanel 使用账号会话
- **状态管理**: Provider
- **存储**: Flutter Secure Storage + SharedPreferences
- **国际化**: Flutter i18n（中文/英文）
- **日志**: 统一日志系统，公网 IP 自动脱敏

## 开发规范

- **权威规范**: `AGENTS.md`（架构、文件大小、测试的硬性规则）
- **文件大小限制**: 所有代码文件硬上限 1500 LOC（不包括文档和生成文件）
- **提交前基线**: 
  - `flutter analyze`（必须）
  - `dart run test/scripts/test_runner.dart unit`（必须）
  - `dart run test/scripts/test_runner.dart integration`（涉及 API/网络时）
  - `dart run test/scripts/test_runner.dart ui`（涉及 UI 时）
- **架构**: 单向依赖：`Presentation -> State -> Service/Repository -> API/Infra`
- **日志**: 使用 `lib/core/services/logger/logger_service.dart` 中的 `appLogger`，禁止使用 `print()` 或 `debugPrint()`

## 🌐 网络架构

本项目采用基于 Dio 的网络层，并通过 `PanelRegistry` 适配不同面板：1Panel 使用 HMAC-SHA256 签名的 V2 OpenAPI，DPanel 使用账号登录与会话令牌。两端共用重试、超时、拦截器与日志能力。

### 🎯 **API 实现状态：生产就绪（789 个 API 路径）**

经过对 1Panel V2 API 的全面分析和实现，本项目提供了**所有已记录 V2 端点的完整覆盖**。基于官方 V2 OpenAPI 规范（**429 个 API 端点**）和多轮验证，客户端包含 844 处路径调用、789 个不同路径：

#### **已实现的 API 客户端（39 个文件）**
- ✅ **AI 管理** - `ai_v2.dart`
- ✅ **应用管理** - `app_v2.dart`
- ✅ **备份管理** - `backup_account_v2.dart`
- ✅ **命令管理** - `command_v2.dart`
- ✅ **容器管理** - `container_v2.dart`, `compose_v2.dart`, `container_log_stream_v2.dart`
- ✅ **定时任务管理** - `cronjob_v2.dart`
- ✅ **仪表板管理** - `dashboard_v2.dart`
- ✅ **数据库管理** - `database_v2.dart`
- ✅ **磁盘管理** - `disk_management_v2.dart`
- ✅ **Docker 管理** - `docker_v2.dart`
- ✅ **文件管理** - `file_v2.dart`
- ✅ **防火墙管理** - `firewall_v2.dart`
- ✅ **主机管理** - `host_v2.dart`, `host_tool_v2.dart`
- ✅ **日志管理** - `logs_v2.dart`
- ✅ **监控管理** - `monitor_v2.dart`
- ✅ **OpenResty 管理** - `openresty_v2.dart`
- ✅ **进程管理** - `process_v2.dart`
- ✅ **运行时管理** - `runtime_v2.dart`
- ✅ **脚本库** - `script_library_v2.dart`
- ✅ **设置管理** - `setting_v2.dart`
- ✅ **快照管理** - `snapshot_v2.dart`
- ✅ **SSH 管理** - `ssh_v2.dart`
- ✅ **SSL 管理** - `ssl_v2.dart`
- ✅ **系统组管理** - `system_group_v2.dart`
- ✅ **任务日志管理** - `task_log_v2.dart`
- ✅ **终端管理** - `terminal_v2.dart`
- ✅ **工具箱管理** - `toolbox_v2.dart`
- ✅ **更新管理** - `update_v2.dart`
- ✅ **用户管理** - `user_v2.dart`
- ✅ **网站管理** - `website_v2.dart`, `website_group_v2.dart`
- ✅ **健康检查** - `health_v2.dart`
- ✅ **告警管理** - `alert_v2.dart`
- ✅ **虚拟机管理** - `vm_v2.dart`
- ✅ **XPack 模型下载** - `xpack_model_downloader_v2.dart`

### 核心组件

- **DioClient**: 统一 HTTP 客户端，支持自动重试和错误处理
- **拦截器系统**:
  - **身份认证**:
    - 1Panel: `HMAC-SHA256(apiKey, "1panel:" + timestamp)`，自动注入 `1Panel-Token` 与 `1Panel-Timestamp`
    - DPanel: 账号登录获取 `accessToken`，后续请求注入 `X-DPanel-Authorization: Bearer <token>`；安全入口 Cookie 与 TOTP 在前置步骤完成
  - 日志记录 (仅调试模式)
  - 指数退避重试机制
  - 自定义异常类型的错误处理
- **面板适配层**: `PanelRegistry` / `PanelAdapter` 负责登录、会话与能力边界
- **API客户端管理**: 多服务器集中客户端管理
- **类型安全**: 强类型数据模型与全面API集成

### 🔍 **验证状态：完成（4 轮全面验证）**

- ✅ **第 1 轮**: 初始 API 实现和身份认证架构
- ✅ **第 2 轮**: 深度模块分析和差距识别
- ✅ **第 3 轮**: 最终完整性验证 - 确认生产就绪状态
- ✅ **第 4 轮**: OpenAPI V2 规范分析，100% 覆盖验证
- ✅ **当前状态**: 所有 58 个 API 模块已实现，139 个数据模型

### 网络功能

- ✅ **自动重试**: 可配置的指数退避重试
- ✅ **错误处理**: 统一异常处理和自定义类型
- ✅ **日志记录**: 全面的请求/响应日志，具备隐私保护
- ✅ **1Panel 身份认证**: 服务器兼容的 HMAC-SHA256 签名与正确的头部信息
- ✅ **DPanel 会话**: 账号登录、访问令牌、安全入口 Cookie 与 TOTP 二次验证
- ✅ **API路径管理**: 所有 1Panel 端点自动处理`/api/v2`前缀
- ✅ **常量管理**: 统一的API配置和路径管理
- ✅ **完整类型安全**: 所有 789 个不同 API 路径均具有强类型模型
- ✅ **统一架构**: 所有 API 客户端采用一致的模式
- ✅ **构建集成**: 模型和序列化的自动代码生成
- ✅ **超时管理**: 所有操作的可配置超时
- ✅ **多服务器支持**: 管理多个 1Panel 与 DPanel 实例
- ✅ **完整V2 API覆盖**: 所有已记录的端点，涵盖 58 个 V2 API 模块
- ✅ **强类型模型**: 139 个全面的数据模型文件，支持JSON序列化
- ✅ **隐私保护**: 日志中自动脱敏公网 IP

### API集成状态

#### ✅ **完整实现概览**
**总覆盖**: 789 个不同 API 路径（844 处调用），来自官方1Panel V2文档的所有功能区域

**API文件**: 58 个 V2 API 模块、34 个客户端文件，完整实现所有功能
**数据模型**: 139 个全面模型文件，涵盖所有功能区域并支持JSON序列化
**代码质量**: 所有文件遵循严格的 LOC 限制（≤1500 LOC 硬上限）

#### ✅ **完整API实现（所有 58 个 V2 API 模块）**
- **AI 管理**: 完整的 Ollama 模型集成和 GPU 监控
- **应用管理**: 完整的应用商店集成和生命周期管理
- **身份认证**: 登录、登出和会话管理
- **备份管理**: 完整的备份操作和恢复功能
- **命令管理**: 命令执行和管理
- **容器管理**: 完整的 Docker 容器、镜像和 Compose 管理
- **定时任务管理**: 带执行日志和统计的调度任务
- **仪表板管理**: 系统仪表板和概览
- **数据库管理**: 带强类型的完整数据库操作
- **磁盘管理**: 磁盘操作和管理
- **Docker 管理**: Docker 服务和集成管理
- **文件管理**: 全面的文件操作和传输功能
- **防火墙管理**: 完整的防火墙规则和端口管理
- **主机管理**: 完整的主机监控和系统管理
- **日志管理**: 系统日志和分析
- **监控管理**: 系统指标和告警管理
- **OpenResty 管理**: OpenResty 配置和管理
- **进程管理**: 进程监控和控制
- **运行时管理**: 完整的运行环境管理
- **脚本库**: 脚本管理和执行
- **设置管理**: 系统配置和快照管理
- **快照管理**: 系统备份快照和恢复
- **SSH 管理**: SSH 配置和密钥管理
- **SSL 管理**: SSL 证书生命周期和 ACME 集成
- **系统组管理**: 完整的系统用户和组管理
- **任务日志管理**: 任务执行日志和历史
- **终端管理**: SSH 会话和命令执行
- **工具箱管理**: 系统工具和实用程序
- **更新管理**: 系统更新和升级管理
- **用户管理**: 认证、角色和权限
- **网站管理**: 完整的网站、域名、SSL 和代理管理

## 📋 前置条件

- 官方 Flutter 3.44.9（Android、iOS、macOS、Windows、Linux 与浏览器轨道）
- Flutter-OH 3.44.9+ohos-1.0.0 与 DevEco Studio 26.0.0（HarmonyOS 构建，独立 SDK checkout，不与官方 Flutter 共用 `.dart_tool`）
- Dart 3.12.2（随上述 Flutter SDK 安装）
- 已开启 API 访问的 1Panel 服务器，或可账号登录的 DPanel 面板

HarmonyOS 环境准备与 Flutter SIG 版本线见 `docs/development/harmonyos_build_and_sideload.md`。

## 🚀 快速开始

1. **克隆仓库**
   ```bash
   git clone <repository-url>
   cd 1Panel-Client
   ```

2. **安装依赖**
   ```bash
   flutter pub get
   ```

3. **连接面板**
   - 1Panel: 在面板「设置 → API 接口」开启 API 并复制 API Key；客户端使用 `HMAC-SHA256(apiKey, "1panel:" + timestamp)` 签名，请求头为 `1Panel-Token` 与 `1Panel-Timestamp`
   - DPanel: 使用用户名与密码登录，可选安全入口与 TOTP 二次验证；登录后客户端使用 `X-DPanel-Authorization: Bearer <token>` 访问接口

4. **运行应用**
   ```bash
   # 调试模式
   flutter run

   # 发布模式
   flutter run --release
   ```

## 📱 平台支持

- ✅ **Android**: 完整支持
- ✅ **iOS / iPadOS**: 支持（iOS 16.0 及以上；SwiftUI 原生轨道 + MDUI3）
- ✅ **HarmonyOS**: 支持（通过 Flutter-OH）
- ✅ **Windows**: 支持（Fluent 原生轨道 + MDUI3）
- ✅ **macOS**: 支持（SwiftUI 原生轨道 + MDUI3）
- ✅ **Linux**: 支持（MDUI3 通用轨道）
- ✅ **Web**: 支持（Flutter Web + MDUI3）

## 🏗️ 项目结构

```
lib/
├── api/v2/              # 类型安全 API 客户端（1Panel V2 APIs）- 58 个 V2 API 模块
│   ├── ai_v2.dart       # AI 管理 API ✅
│   ├── app_v2.dart      # 应用管理 API ✅
│   ├── backup_account_v2.dart  # 备份账户 API ✅
│   ├── command_v2.dart         # 命令管理 API ✅
│   ├── compose_v2.dart         # Docker Compose API ✅
│   ├── container_v2.dart       # 容器管理 API ✅
│   ├── cronjob_v2.dart         # 定时任务管理 API ✅
│   ├── dashboard_v2.dart       # 仪表板 API ✅
│   ├── database_v2.dart        # 数据库管理 API ✅
│   ├── disk_management_v2.dart # 磁盘管理 API ✅
│   ├── docker_v2.dart          # Docker 服务 API ✅
│   ├── file_v2.dart            # 文件管理 API ✅
│   ├── firewall_v2.dart        # 防火墙管理 API ✅
│   ├── host_v2.dart            # 主机管理 API ✅
│   ├── host_tool_v2.dart       # 主机工具 API ✅
│   ├── logs_v2.dart            # 日志系统 API ✅
│   ├── monitor_v2.dart         # 监控 API ✅
│   ├── openresty_v2.dart       # OpenResty API ✅
│   ├── process_v2.dart         # 进程管理 API ✅
│   ├── runtime_v2.dart         # 运行时管理 API ✅
│   ├── script_library_v2.dart  # 脚本库 API ✅
│   ├── setting_v2.dart         # 设置 API ✅
│   ├── snapshot_v2.dart        # 快照 API ✅
│   ├── ssh_v2.dart             # SSH 管理 API ✅
│   ├── ssl_v2.dart             # SSL 管理 API ✅
│   ├── system_group_v2.dart    # 系统组 API ✅
│   ├── task_log_v2.dart        # 任务日志 API ✅
│   ├── terminal_v2.dart        # 终端 API ✅
│   ├── toolbox_v2.dart         # 工具箱 API ✅
│   ├── update_v2.dart          # 更新管理 API ✅
│   ├── user_v2.dart            # 用户管理 API ✅
│   ├── website_v2.dart         # 网站管理 API ✅
│   └── website_group_v2.dart   # 网站组 API ✅
├── core/                # 核心功能
│   ├── config/         # 应用配置
│   │   ├── api_constants.dart    # API 常量和路径 ✅
│   │   ├── api_config.dart       # API 配置管理 ✅
│   │   └── logger_config.dart    # 日志配置 ✅
│   ├── network/        # 网络层
│   │   ├── dio_client.dart       # Dio HTTP 客户端包装器 ✅
│   │   ├── network_exceptions.dart # 自定义异常类型 ✅
│   │   └── interceptors/         # 请求拦截器
│   │       ├── auth_interceptor.dart   # 1Panel 身份认证 ✅
│   │       ├── logging_interceptor.dart # 请求/响应日志 ✅
│   │       ├── retry_interceptor.dart   # 自动重试 ✅
│   │       └── business_response_interceptor.dart # 业务逻辑处理 ✅
│   ├── services/       # 核心服务
│   │   └── logger/
│   │       ├── logger_service.dart  # 统一日志，具备 IP 脱敏 ✅
│   │       ├── log_file_manager_service.dart # 日志文件管理 ✅
│   │       └── log_preferences_service.dart  # 日志设置 ✅
│   └── i18n/           # 国际化
│       └── app_localizations.dart   # 本地化 ✅
├── data/               # 数据层
│   ├── panels/         # 面板适配器与注册表（1Panel、DPanel）
│   └── models/         # 强类型数据模型（139 个文件）
│       ├── common_models.dart       # 共享模型 ✅
│       ├── ai_models.dart           # AI 管理模型 ✅
│       ├── app_models.dart          # 应用模型 ✅
│       ├── auth_models.dart         # 身份认证模型 ✅
│       ├── backup_account_models.dart # 备份模型 ✅
│       ├── container_models.dart    # 容器模型 ✅
│       ├── cronjob_models.dart      # 定时任务模型 ✅
│       ├── dashboard_models.dart    # 仪表板模型 ✅
│       ├── database_models.dart     # 数据库模型 ✅
│       ├── file_models.dart         # 文件管理模型 ✅
│       ├── host_models.dart         # 主机管理模型 ✅
│       ├── logs_models.dart         # 日志系统模型 ✅
│       ├── system_group_models.dart # 系统组模型 ✅
│       └── ... (64 个其他模型文件) # 完整模型覆盖
├── features/           # 32 个功能模块
│   ├── ai/             # AI 管理（Ollama、MCP 服务器、代理）
│   ├── apps/           # 应用商店管理
│   ├── auth/           # 身份认证
│   ├── backups/        # 备份与恢复
│   ├── commands/       # 命令管理
│   ├── containers/     # Docker 容器管理
│   ├── cronjobs/       # 定时任务
│   ├── dashboard/      # 仪表板
│   ├── databases/      # 数据库管理
│   ├── files/          # 文件管理
│   ├── firewall/       # 防火墙管理
│   ├── group/          # 分组管理
│   ├── groups/         # 群组管理
│   ├── host_assets/    # 主机资产管理
│   ├── logs/           # 日志中心
│   ├── monitoring/     # 监控面板
│   ├── onboarding/     # 新手引导
│   ├── openresty/      # OpenResty 管理
│   ├── operations/     # 运维操作
│   ├── operations_center/ # 运维中心
│   ├── orchestration/  # Docker Compose 编排
│   ├── processes/      # 进程管理
│   ├── runtimes/       # 运行时管理
│   ├── script_library/ # 脚本库
│   ├── security/       # 应用安全锁
│   ├── security_gateway/ # 安全网关
│   ├── server/         # 服务器管理
│   ├── settings/       # 系统设置
│   ├── shell/          # 应用壳与导航
│   ├── ssh/            # SSH 管理
│   ├── terminal/       # 终端工作台
│   ├── toolbox/        # 工具箱
│   └── websites/       # 网站管理
├── shared/             # 共享组件与常量
│   ├── constants/      # 应用常量
│   ├── widgets/        # 可复用 UI 组件
│   └── security_gateway/ # 安全网关共享层
└── main.dart           # 应用入口点
```

## 🔧 开发

### 常用命令

```bash
# 安装依赖
flutter pub get

# 调试模式运行应用
flutter run

# 发布模式运行应用
flutter run --release

# 运行测试
flutter test

# 代码分析
flutter analyze

# 生产构建
flutter build apk --release
flutter build appbundle
```

### 代码生成

项目使用 Dio 实现类型安全的 API 客户端。修改 JSON 模型定义后，运行：

```bash
flutter packages pub run build_runner build
```

### HarmonyOS 专属构建

HarmonyOS 构建使用独立的 Flutter-OH SDK（当前基线 `3.44.9+ohos-1.0.0`），与官方 Flutter `3.44.9` 并存。参与 HarmonyOS 开发需要自行安装 Flutter-OH 3.44.9、DevEco Studio 26.0.0 Release，并配置 `DEVECO_SDK_HOME` 与 `hvigorw`、`ohpm`、`node`、`hdc` 路径，完整步骤见 `docs/development/harmonyos_build_and_sideload.md` 的「参与开发的 HarmonyOS 环境准备」。

- 非 HarmonyOS 平台继续使用官方 `flutter`；HarmonyOS 构建、运行与排障统一使用 HMOS 专属 `hflutter`，避免混用缓存。`hflutter` 是 shell 包装，等价完整路径 `<Flutter-OH>/bin/flutter`。
- 首次编译、切换 HMOS Flutter 分支/版本后，先执行：

```bash
export DEVECO_SDK_HOME="<DevEco>/Contents/sdk"
export PATH="<DevEco>/Contents/tools/hvigor/bin:<DevEco>/Contents/tools/ohpm/bin:<DevEco>/Contents/tools/node/bin:<DevEco>/Contents/sdk/default/openharmony/toolchains:$PATH"
hflutter precache --ohos
hflutter pub get
hflutter build hap --debug --no-codesign
```

- 每次换 SDK 构建前重新执行 `hflutter pub get`；两套 SDK 的 `package_config.json` 与 `.dart_tool` 互相覆盖，混用会让 framework 指向另一套 SDK。
- `ohos/local.properties` 需要正确指向 `flutter.sdk`、`hwsdk.dir`、`nodejs.dir`，该文件为本地配置，不随仓库分发。
- `ohos/entry/src/main/ets/plugins/OhosCompatibilityPluginRegistrant.ets` 负责补齐当前 HMOS Flutter 分支缺失的启动关键插件通道（`shared_preferences`、`package_info_plus`、`path_provider`、`flutter_secure_storage`）；若设备日志再次出现 `No registered handler for message`，优先检查这里是否被遗漏或被生成流程覆盖。
- 若 `hflutter run` 卡在 `waiting for a debug connection`，且设备日志出现 `Wrong full snapshot version`，优先按下列顺序清理并重拉 HMOS artifacts：

```bash
hflutter clean
rm -rf .dart_tool/flutter_build build/ohos ohos/.hvigor ohos/entry/build
hflutter precache --force --ohos
hflutter pub get
hflutter build hap --debug --no-codesign
```

- 若 Flutter-OH 远端缺少对应版本的正式 tag，`flutter --version` 会按最近标签推算版本号。在本机 SDK 仓库 HEAD 建同名标签后删除 `bin/cache/flutter.version.json` 与仓库根目录 `version` 文件重新生成即可。
- 当前项目通过 `pubspec_overrides.yaml` 锁定 `wakelock_plus: 1.4.0`，并把 `device_info_plus`、`chewie`、`xterm`、`url_launcher_ohos` 指向 `third_party/patched_packages` 下的跨 SDK 兼容件，同时兼容官方 Flutter 与 Flutter-OH。
- 当前 HMOS 兼容层走“Dart 共享业务 + OHOS 本地插件补齐缺失通道”路线，禁止为 HarmonyOS 单独分叉一套业务逻辑。
- 只有在确认没有 Flutter / Git 进程占用时，才处理 HMOS Flutter SDK 的 `.upgrade_lock` 或仓库内 `.git/index.lock`。
- Flutter SIG 版本线与参考文档：`docs/development/harmonyos_build_and_sideload.md`；示例与文档仓库 `https://gitcode.com/CPF-Flutter/flutter_samples`。

### 日志记录

应用使用全面的日志系统配合 `appLogger`。日志特性：
- **按构建模式过滤**: 调试模式详细，发布模式最简
- **按包分类**: 便于过滤
- **结构化**: 带有适当格式和上下文
- **隐私保护**: 自动脱敏公网 IP 地址
- **文件输出**: 所有环境均可导出日志文件

## 📝 开发须知

### 网络请求

所有网络请求都通过统一的 Dio 客户端处理：
- **自动重试** (3次，指数退避)
- **错误处理** 使用自定义异常类型
- **请求日志** (仅调试模式)
- **1Panel 身份认证** 自动生成 HMAC-SHA256 签名并注入 `1Panel-Token` 与 `1Panel-Timestamp`
- **DPanel 会话** 账号登录获取访问令牌，后续请求注入 `X-DPanel-Authorization`
- **API路径管理** 1Panel 自动处理 `/api/v2` 前缀

### API集成

1Panel 使用 V2 API，DPanel 使用其面板接口，两者通过 `PanelRegistry` 隔离：
- **类型安全客户端** 基于 Dio 实现
- **1Panel 身份认证**:
  - 签名生成: `HMAC-SHA256(apiKey, "1panel:" + timestamp)`
  - 自动时间戳和签名头部 (`1Panel-Token`, `1Panel-Timestamp`)
  - **API路径前缀**: 所有端点使用 `/api/v2` 前缀
- **DPanel 身份认证**:
  - 账号密码登录获取 `accessToken`
  - 可选安全入口 Cookie 与 TOTP
  - 后续请求使用 `X-DPanel-Authorization: Bearer <token>`
- **全面错误处理** 针对网络问题
- **多服务器支持** 管理多个 1Panel 与 DPanel 实例

### 1Panel 身份认证流程

1. **请求准备**: 每个 API 请求自动包含:
   - `1Panel-Token`: HMAC-SHA256 签名
   - `1Panel-Timestamp`: 当前时间戳（**秒级**）
   - `Content-Type`: `application/json`
   - `Accept`: `application/json`
   - `User-Agent`: `1Panel-Flutter-App/1.0.0`

2. **签名生成**:
   ```dart
   import 'dart:convert';
   import 'package:crypto/crypto.dart';

   final message = '1panel:$timestamp';
   final token = Hmac(sha256, utf8.encode(apiKey))
       .convert(utf8.encode(message))
       .toString();
   ```

3. **API路径结构**: 所有端点使用 `/api/v2` 前缀:
   ```dart
   // 示例: /api/v2/ai/ollama/model
   final fullPath = '/api/v2$endpoint';
   ```

4. **自动头部注入**: 所有必需头部自动添加到每个请求

### 代码质量

- **无 print 语句**: 使用统一日志系统
- **类型安全**: 基于 Dio 的 API 客户端
- **错误处理**: 全面异常处理
- **测试**: 使用 Mockito 测试网络操作
- **代码组织**: 清晰架构，职责分离
- **文件大小限制**: 所有代码文件 ≤1500 LOC

## 📄 文档

### 用户文档
- [部署指南](docs/zh-CN/DEPLOY.md) - 构建和部署应用
- [用户指南](docs/zh-CN/GUIDE.md) - 完整用户手册
- [测试指南](docs/zh-CN/TESTING.md) - 测试文档
- [隐私政策](docs/PRIVACY_POLICY.zh-CN.md)
- [服务条款](docs/TERMS_OF_SERVICE.md)
- [日志与数据保留政策](docs/LOGGING_POLICY.md)
- [第三方许可证声明](THIRD_PARTY_LICENSES.md)
- [安全策略](SECURITY.md)
- [贡献指南](CONTRIBUTING.md)
- [行为准则](CODE_OF_CONDUCT.md)

### API 文档
- [1Panel V2 API 规范](docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json) - 来自 1Panel 子模块的 Swagger/OpenAPI 规范

### 开发文档
- [开发文档](docs/development/)

## 🤝 贡献

1. 遵循既定代码规范
2. 使用统一日志系统 (无print语句)
3. 为新功能编写测试
4. 按需更新文档
5. 遵循清洁架构原则

## 📄 许可证

本项目采用 **GNU 通用公共许可证 v3.0 (GPL-3.0)**。

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)

### GPL-3.0 意味着什么？

- ✅ **自由使用** - 将此软件用于任何目的
- ✅ **自由学习** - 访问和学习源代码
- ✅ **自由分享** - 重新分发软件副本
- ✅ **自由修改** - 修改并分发您的修改
- ⚠️ **必须公开源码** - 如果您分发本软件或其衍生作品，必须提供源代码
- ⚠️ **相同许可证** - 衍生作品必须采用 GPL-3.0 许可证
- ⚠️ **记录变更** - 必须记录您对软件所做的更改

详见 [LICENSE](LICENSE) 文件获取完整许可证文本。

## 🔗 相关项目

- [1Panel 服务器](https://github.com/1Panel-dev/1Panel) - 1Panel 服务器
- [DPanel](https://github.com/donknap/dpanel) - 轻量化 Docker 可视化管理面板
- [Dio HTTP 客户端](https://github.com/cfug/dio) - 我们使用的 HTTP 客户端库
- [Flutter](https://flutter.dev/) - UI 框架
