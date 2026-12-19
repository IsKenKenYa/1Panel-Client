<p align="center">
  <img src="assets/branding/app_icon_master.png" alt="KenPanel Logo" width="120" />
</p>

<h1 align="center">KenPanel</h1>

<p align="center">
  <a href="https://github.com/IsKenKenYa/1Panel-Client/releases"><img src="https://img.shields.io/badge/version-0.6.2%2B1-blue.svg" alt="Version" /></a>
  <a href="https://github.com/IsKenKenYa/1Panel-Client/blob/dev-v2/LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-green.svg" alt="License" /></a>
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
  <img src="https://img.shields.io/badge/panels-1Panel%20%7C%20DPanel-6C5CE7" alt="Supported panels: 1Panel, DPanel" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/%E7%AE%97%E5%8A%9B%E8%B5%9E%E5%8A%A9-%E5%A4%A9%E6%8A%80%E8%B0%B7%EF%BC%88%E7%A6%8F%E5%B7%9E%EF%BC%89%E7%A7%91%E6%8A%80%E6%9C%89%E9%99%90%E5%85%AC%E5%8F%B8-6C5CE7?labelColor=1F2937" alt="算力赞助：天技谷（福州）科技有限公司">
</p>

<p align="center">A cross-platform third-party client for mainstream Linux panels (1Panel, DPanel, and community adapters).</p>

<p align="center">
  <a href="README.zh.md">中文文档</a> | <strong>English</strong>
</p>

> KenPanel is an independent third-party client. It has no affiliation with, endorsement from, or sponsorship by
> the official teams of 1Panel, DPanel, or other panel projects. Panel names are used only to describe compatibility.

---

## What It Is

- A client for users of 1Panel, DPanel, and other mainstream panels, bringing common operations to mobile, desktop, and the browser
- Built around multi-server switching, quick status reading, and common operations in one place
- Adapts different panels in one interface so you can work across them without hopping between web dashboards

## Who It Is For

- Users who manage multiple 1Panel, DPanel, or other panel servers
- Operators who want fast access to status and common actions away from the browser
- Early adopters who want to try new client workflows and share feedback

## Supported Panels

| Panel | Status | Coverage |
| --- | --- | --- |
| 1Panel | Full | Complete V2 API coverage: dashboard, containers, files, websites, apps, databases, AI, firewall, backups, cronjobs, and 59 V2 API modules in total |
| DPanel | Basic | Panel overview and container workspace: containers, images, networks, volumes, compose |

Panel adapters are registered under `lib/data/panels/`; adding a panel means implementing `PanelAdapter` and registering it in the `PanelRegistry`. Confirm that the panel exposes the endpoints required by the client before connecting.

### 1Panel Version Compatibility

| KenPanel Version | Target 1Panel Version | Status | Notes |
| --- | --- | --- | --- |
| `v0.7.2` | `1Panel v2.5.1` (`806de6307`) | Released baseline | Targets `1Panel v2.5.1` OpenAPI (822 endpoint records, 810 distinct paths, 58 tags) |
| Next release (`Unreleased` on `dev-v2`) | `1Panel v2.6.1` (`6a889e606`) | In progress | Adapting `1Panel v2.6.1` APIs (830 OpenAPI records / 818 paths / 59 tags, plus 23 Go router endpoints) and four-platform native UI parity |

## What You Can Do

The client adapts 1Panel and DPanel at different depths; the available capabilities depend on the panel type.

### 1Panel (Full Adaptation)

1Panel coverage includes **59 V2 API modules and 820 distinct API paths**.

#### Core Management (8 Main Modules)
- **Dashboard**: Real-time system monitoring with CPU, memory, disk, and network I/O metrics
- **File Management**: Complete file operations including browse, edit, upload/download, recycle bin, transfer manager, favorites, and mount points
- **Container Management**: Full Docker lifecycle management with containers, images, compose orchestration, networks, and volumes
- **Application Management**: App store integration with installation, updates, and lifecycle management
- **Website Management**: Complete website operations including SSL certificates, domain management, routing rules, and configuration center
- **AI Management**: Ollama model management, AI agent configuration, GPU monitoring, and domain binding
- **Database Management**: Full support for MySQL/MariaDB, PostgreSQL, and Redis with backup and user management
- **Settings**: System configuration, security settings, snapshots, and panel updates

#### Advanced Operations (14 Additional Modules)
- **Firewall Management**: Rules, IP whitelist, and port management
- **Backup & Restore**: Backup accounts, records, and complete recovery operations
- **Cronjob Management**: Scheduled tasks with execution history and logs
- **Runtime Management**: PHP extensions/configuration, Node modules/scripts, and Supervisor process management
- **SSH Management**: SSH settings, certificates, logs, and session management
- **Process Management**: System process monitoring and control
- **Host Management**: Host assets and system information
- **Command Management**: Command execution and history
- **Script Library**: Script management and execution
- **Log Center**: System logs and task log viewing
- **Toolbox**: Device management, disk operations, ClamAV, Fail2ban, and FTP
- **OpenResty**: Configuration management and source editing
- **Monitoring**: Real-time metrics with chart visualization
- **Terminal**: SSH terminal access

### DPanel (Basic Adaptation)

DPanel coverage includes the panel overview and container workspace:

- **Panel overview**: panel version and Lite/Standard form, system information, Docker version, container and image counts, CPU and memory
- **Containers**: list, start/stop, pause/unpause, restart, and inspect
- **Images, networks, volumes, and compose**: section lists with basic information
- **Account login**: username and password, optional security entrance and TOTP verification

## Cross-Panel Features

- Multi-server switching and management with panel-specific connections
- Unified logging system with privacy protection (automatic IP masking)
- Complete internationalization (Chinese/English)
- Adaptive interface for phones, tablets, desktop, and the browser
- 1Panel uses API Key + HMAC-SHA256 signatures; DPanel uses account sessions
- 1Panel in-app session, MFA, and Passkey management

## First-Time Setup

### 1Panel: Enable API Access

To use a 1Panel server, you **must enable API access** on the panel:

1. **Enable API & Get Key**: Log into your 1Panel Web dashboard. Go to **Panel Settings** -> **API Interface** (面板设置 -> API 接口). Toggle the API switch to **Enable**. Copy your API Key.
2. **Configure IP Whitelist**: In the same API settings section, add the allowed IPs. If you use a mobile network where your IP changes frequently, add `0.0.0.0/0` to allow all IP addresses. If you have a static IP or VPN, add that specific IP.
3. **Install the Client**: Install the KenPanel app on your device.
4. **Add Server**: Open the app, add a server, select the 1Panel panel type, and enter your server URL (e.g., `https://panel.example.com:port`) and the **API Key** you copied.
5. **Connect**: Test the connection and save.

The client signs each request with `HMAC-SHA256(apiKey, "1panel:" + timestamp)` and sends `1Panel-Token` and `1Panel-Timestamp`; the API key never appears in the request URL.

### DPanel: Sign In With Panel Account

1. **Install the Client**: Install the KenPanel app on your device.
2. **Add Server**: Open the app, add a server, and select the DPanel panel type.
3. **Enter the URL**: Enter the DPanel panel URL.
4. **Enter Credentials**: Enter the username and password; fill in the security entrance or TOTP code when the panel requires them.
5. **Connect**: Test the connection and save.

## Release Channels

- `debug-*` tags publish internal debug APKs for development and regression verification.
- `beta-*` tags publish public beta APKs for feedback collection.
- `pre-release-*` tags publish candidate APKs before stable release.
- `v*` tags publish stable releases.
- All tags are created from `dev-v2`.
- Each tag publishes three `kenpanel-*` APKs split by ABI (`arm64-v8a`, `armeabi-v7a`, `x86_64`); the release body is generated from the changelog.
- Android supports in-app update checks, downloads the package for the device ABI, verifies its SHA-256 digest, and opens the system installer. Automatic checks can be disabled under "Software update", with an optional Wi-Fi-only download switch.
- iOS, macOS, Windows, Linux, Web, and HarmonyOS open the Releases page after checking for updates.
- The official feedback channel is GitHub Issues:
  - [Issues](https://github.com/IsKenKenYa/1Panel-Client/issues)

## Recent Updates

### 0.6.2

- Fixed the Android release startup crash by preserving reflection constructors for `RoomDatabase`, `Worker`, `InputMerger`, and `VersionedParcelable` under R8.
- Enabled `v1`, `v2`, and `v3` APK signing for Honor MagicOS and third-party installer certificate checks.

### 0.6.1

- Added DPanel multi-panel adaptation and onboarding.
- Added runtime switching between MDUI3 and liquid glass render modes.
- Completed V2 system and task log endpoints and added app icon disk caching.
- Migrated the Android build to Kotlin DSL and upgraded Gradle, AGP, and Kotlin.

See [CHANGELOG.md](CHANGELOG.md) for the full history.

## 🛠️ Technology Stack

- **Framework**: Flutter 3.44.9 + MDUI3 (Android, Linux, Web); SwiftUI / Fluent native tracks on Apple and Windows; Flutter-OH 3.44.9+ohos-1.0.0 for HarmonyOS
- **Networking**: Dio HTTP client with unified retry, error handling, and logging
- **Panel adapters**: `PanelRegistry` / `PanelAdapter`; 1Panel uses HMAC-SHA256 API keys, DPanel uses account sessions
- **State Management**: Provider
- **Storage**: Flutter Secure Storage + SharedPreferences
- **Internationalization**: Flutter i18n (English/Chinese)
- **Logging**: Unified logging system with privacy protection (IP masking)

## Development Standards

- **Authoritative standards**: `AGENTS.md` (hard rules for architecture, file size, testing)
- **File size limits**: 1500 LOC hard cap for all code files (excluding docs and generated files)
- **Pre-commit baseline**: 
  - `flutter analyze` (mandatory)
  - `dart run test/scripts/test_runner.dart unit` (mandatory)
  - `dart run test/scripts/test_runner.dart integration` (when touching API/network)
  - `dart run test/scripts/test_runner.dart ui` (when touching UI)
- **Architecture**: One-way dependencies: `Presentation -> State -> Service/Repository -> API/Infra`
- **Logging**: Use `appLogger` from `lib/core/services/logger/logger_service.dart`, never `print()` or `debugPrint()`

## 🌐 Network Architecture

The app uses a Dio-based network layer and routes each panel through `PanelRegistry`: 1Panel uses the signed V2 OpenAPI with HMAC-SHA256, while DPanel uses account login and a session token. Both share retries, timeouts, interceptors, and logging.

### 🎯 **API Implementation Status: Production Ready (820 API Paths)**

After comprehensive analysis and implementation of the 1Panel V2 API, this project provides **complete coverage of all documented V2 endpoints**. Based on the official V2 OpenAPI specification with **429 API endpoints** and multiple verification rounds, the client contains 875 call sites across 820 distinct paths:

#### **Implemented API Clients (39 files)**
- ✅ **AI Management** - `ai_v2.dart`
- ✅ **App Management** - `app_v2.dart`
- ✅ **Backup Management** - `backup_account_v2.dart`
- ✅ **Command Management** - `command_v2.dart`
- ✅ **Container Management** - `container_v2.dart`, `compose_v2.dart`, `container_log_stream_v2.dart`
- ✅ **Cronjob Management** - `cronjob_v2.dart`
- ✅ **Dashboard Management** - `dashboard_v2.dart`
- ✅ **Database Management** - `database_v2.dart`
- ✅ **Disk Management** - `disk_management_v2.dart`
- ✅ **Docker Management** - `docker_v2.dart`
- ✅ **File Management** - `file_v2.dart`
- ✅ **Firewall Management** - `firewall_v2.dart`
- ✅ **Host Management** - `host_v2.dart`, `host_tool_v2.dart`
- ✅ **Logs Management** - `logs_v2.dart`
- ✅ **Monitoring Management** - `monitor_v2.dart`
- ✅ **OpenResty Management** - `openresty_v2.dart`
- ✅ **Process Management** - `process_v2.dart`
- ✅ **Runtime Management** - `runtime_v2.dart`
- ✅ **Script Library** - `script_library_v2.dart`
- ✅ **Settings Management** - `setting_v2.dart`
- ✅ **Snapshot Management** - `snapshot_v2.dart`
- ✅ **SSH Management** - `ssh_v2.dart`
- ✅ **SSL Management** - `ssl_v2.dart`
- ✅ **System Group Management** - `system_group_v2.dart`
- ✅ **Task Log Management** - `task_log_v2.dart`
- ✅ **Terminal Management** - `terminal_v2.dart`
- ✅ **Toolbox Management** - `toolbox_v2.dart`
- ✅ **Update Management** - `update_v2.dart`
- ✅ **User Management** - `user_v2.dart`
- ✅ **Website Management** - `website_v2.dart`, `website_group_v2.dart`
- ✅ **Health Check** - `health_v2.dart`
- ✅ **Alert Management** - `alert_v2.dart`
- ✅ **Virtual Machine Management** - `vm_v2.dart`
- ✅ **XPack Model Download** - `xpack_model_downloader_v2.dart`

### Core Components

- **DioClient**: Unified HTTP client with automatic retry and error handling
- **Interceptors**:
  - **Authentication**:
    - 1Panel: `HMAC-SHA256(apiKey, "1panel:" + timestamp)`, with automatic `1Panel-Token` and `1Panel-Timestamp` headers
    - DPanel: account login returns an `accessToken`; later requests send `X-DPanel-Authorization: Bearer <token>`, with the optional safety entrance cookie and TOTP handled during login
  - Logging (Debug mode only)
  - Retry mechanism with exponential backoff
  - Error handling with custom exception types
- **Panel adapters**: `PanelRegistry` / `PanelAdapter` own login, sessions, and capability boundaries
- **API Client Management**: Centralized client management for multiple servers
- **Type Safety**: Strong-typed data models with comprehensive API integration

### 🔍 **Verification Status: Complete (4 Comprehensive Rounds)**

- ✅ **Round 1**: Initial API implementation and authentication architecture
- ✅ **Round 2**: Deep module analysis and gap identification
- ✅ **Round 3**: Final integrity verification - Production ready status confirmed
- ✅ **Round 4**: OpenAPI V2 specification analysis with 100% coverage verification
- ✅ **Current Status**: All 59 API modules implemented with 141 data models

### Network Features

- ✅ **Automatic Retry**: Configurable retry with exponential backoff
- ✅ **Error Handling**: Unified exception handling with custom types
- ✅ **Logging**: Comprehensive request/response logging with privacy protection
- ✅ **1Panel Authentication**: Server-compatible HMAC-SHA256 signatures with proper headers
- ✅ **DPanel Session**: Account login, access token, safety entrance cookie, and TOTP verification
- ✅ **API Path Management**: Automatic `/api/v2` prefix handling for 1Panel endpoints
- ✅ **Constants Management**: Unified API configuration and path management
- ✅ **Complete Type Safety**: All 820 distinct API paths with strongly-typed models
- ✅ **Unified Architecture**: Consistent patterns across all API clients
- ✅ **Build Integration**: Automated code generation for models and serialization
- ✅ **Timeout Management**: Configurable timeouts for all operations
- ✅ **Multi-server Support**: Manage multiple 1Panel and DPanel instances
- ✅ **Complete V2 API Coverage**: All documented endpoints across 59 V2 API modules
- ✅ **Strong-Typed Models**: 141 comprehensive data model files with JSON serialization
- ✅ **Privacy Protection**: Automatic public IP masking in logs

### API Integration Status

#### ✅ **Complete Implementation Overview**
**Total Coverage**: 820 distinct API paths (875 call sites) across all functional areas from official 1Panel V2 documentation

**API Files**: 59 V2 API modules with 35 client files and complete implementation
**Data Models**: 141 comprehensive model files covering all functional areas with JSON serialization
**Code Quality**: All files follow strict LOC limits (≤1500 LOC hard cap)

#### ✅ **Complete API Implementation (All 59 V2 API modules)**
- **AI Management**: Complete Ollama model integration and GPU monitoring
- **Application Management**: Full app store integration and lifecycle management
- **Authentication**: Login, logout, and session management
- **Backup Management**: Complete backup operations and recovery functionality
- **Command Management**: Command execution and management
- **Container Management**: Full Docker container, image, and compose management
- **Cronjob Management**: Scheduled tasks with execution logs and statistics
- **Dashboard Management**: System dashboard and overview
- **Database Management**: Complete database operations with strong typing
- **Disk Management**: Disk operations and management
- **Docker Management**: Docker service and integration management
- **File Management**: Comprehensive file operations and transfer capabilities
- **Firewall Management**: Complete firewall rules and port management
- **Host Management**: Complete host monitoring and system management
- **Logs Management**: System logging and analysis
- **Monitoring Management**: System metrics and alert management
- **OpenResty Management**: OpenResty configuration and management
- **Process Management**: Process monitoring and control
- **Runtime Management**: Complete runtime environment management
- **Script Library**: Script management and execution
- **Settings Management**: System configuration and snapshot management
- **Snapshot Management**: System backup snapshots and recovery
- **SSH Management**: SSH configuration and key management
- **SSL Management**: SSL certificate lifecycle and ACME integration
- **System Group Management**: Complete system user and group management
- **Task Log Management**: Task execution logs and history
- **Terminal Management**: SSH session and command execution
- **Toolbox Management**: System tools and utilities
- **Update Management**: System update and upgrade management
- **User Management**: Authentication, roles, and permissions
- **Website Management**: Full website, domain, SSL, and proxy management

#### 🔧 **Architecture Highlights**

**Complete Data Model Coverage** (141 files):
- `common_models.dart` - Shared models (OperateByID, PageResult, etc.)
- `ai_models.dart` - AI and Ollama management models
- `app_models.dart`, `app_config_models.dart`, `app_store_models.dart` - Application management
- `auth_models.dart` - Authentication and session models
- `backup_account_models.dart`, `backup_models.dart`, `backup_request_models.dart` - Backup operations
- `command_models.dart` - Command execution models
- `container_models.dart`, `container_extension_models.dart` - Container lifecycle and resources
- `cronjob_models.dart` + 4 related files - Complete cronjob management
- `dashboard_models.dart` - Dashboard and overview models
- `database_models.dart`, `database_option_models.dart` - Database management with enums
- `disk_management_models.dart` - Disk operations models
- `docker_models.dart` - Docker service models
- `file_models.dart`, `file_transfer_models.dart` - File operations and transfers
- `firewall_models.dart` - Firewall rules and port management
- `host_models.dart` + 3 related files - Complete host management
- `logs_models.dart` - Comprehensive logging system models
- `monitoring_models.dart` - System metrics and alerts
- `openresty_models.dart` - OpenResty configuration models
- `process_models.dart` + 2 related files - Process management
- `runtime_models.dart` - Runtime environment models
- `script_library_models.dart` - Script management models
- `security_models.dart` - Security scanning and access control
- `setting_models.dart` - System configuration models
- `snapshot_models.dart` - Backup snapshot models
- `ssh_*.dart` (4 files) - Complete SSH management
- `ssl_models.dart` - SSL certificate and ACME models
- `system_group_models.dart` - System group management
- `task_log_models.dart` - Task execution logs
- `terminal_models.dart` - Terminal and SSH session models
- `toolbox_models.dart`, `tool_models.dart` - System tools
- `update_models.dart`, `upgrade_models.dart` - Update management
- `user_models.dart` - User authentication and roles
- `website_models.dart`, `website_group_models.dart` - Website management
- Plus specialized subdirectories: `ai/`, `file/`, `runtime/` for complex models

**Consistent Patterns**:
- All APIs use `ApiConstants.buildApiPath()` for `/api/v2` prefix
- Strong-typed request/response models with Equatable
- Unified error handling and response parsing
- Consistent parameter naming and documentation
- Standardized async/await patterns

## 📋 Prerequisites

- Flutter 3.44.9 for Android, iOS, macOS, Windows, Linux and the browser track
- Flutter-OH 3.44.9+ohos-1.0.0 plus DevEco Studio 26.0.0 for HarmonyOS builds (separate SDK checkout, do not share `.dart_tool` with the official Flutter)
- Dart 3.12.2 (installed with the Flutter SDKs above)
- A 1Panel server with API access enabled, or a DPanel panel that accepts account login

HarmonyOS environment setup and the Flutter SIG version line are documented in `docs/development/harmonyos_build_and_sideload.md`.

## 🚀 Getting Started

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd 1Panel-Client
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Connect a panel**
   - 1Panel: enable API access under **Panel Settings → API Interface**, copy the API Key; the client signs with `HMAC-SHA256(apiKey, "1panel:" + timestamp)` and sends `1Panel-Token` and `1Panel-Timestamp`
   - DPanel: sign in with username and password, with optional safety entrance and TOTP; later requests use `X-DPanel-Authorization: Bearer <token>`

4. **Run the application**
   ```bash
   # Debug mode
   flutter run

   # Release mode
   flutter run --release
   ```

## 📱 Platform Support

- ✅ **Android**: Full support
- ✅ **iOS / iPadOS**: Supported (iOS 16.0+; SwiftUI native track + MDUI3)
- ✅ **HarmonyOS**: Supported (via Flutter-OH)
- ✅ **Windows**: Supported (Fluent native track + MDUI3)
- ✅ **macOS**: Supported (SwiftUI native track + MDUI3)
- ✅ **Linux**: Supported (MDUI3 common track)
- ✅ **Web**: Supported (Flutter Web + MDUI3)

## 🏗️ Project Structure

```
lib/
├── api/v2/              # Type-safe API clients (1Panel V2 APIs) - 59 V2 API modules
│   ├── ai_v2.dart       # AI management API ✅
│   ├── app_v2.dart      # Application management API ✅
│   ├── backup_account_v2.dart  # Backup account API ✅
│   ├── command_v2.dart         # Command management API ✅
│   ├── compose_v2.dart         # Docker Compose API ✅
│   ├── container_v2.dart       # Container management API ✅
│   ├── cronjob_v2.dart         # Cronjob management API ✅
│   ├── dashboard_v2.dart       # Dashboard API ✅
│   ├── database_v2.dart        # Database management API ✅
│   ├── disk_management_v2.dart # Disk management API ✅
│   ├── docker_v2.dart          # Docker service API ✅
│   ├── file_v2.dart            # File management API ✅
│   ├── firewall_v2.dart        # Firewall management API ✅
│   ├── host_v2.dart            # Host management API ✅
│   ├── host_tool_v2.dart       # Host tools API ✅
│   ├── logs_v2.dart            # Logging system API ✅
│   ├── monitor_v2.dart         # Monitoring API ✅
│   ├── openresty_v2.dart       # OpenResty API ✅
│   ├── process_v2.dart         # Process management API ✅
│   ├── runtime_v2.dart         # Runtime management API ✅
│   ├── script_library_v2.dart  # Script library API ✅
│   ├── setting_v2.dart         # Settings API ✅
│   ├── snapshot_v2.dart        # Snapshot API ✅
│   ├── ssh_v2.dart             # SSH management API ✅
│   ├── ssl_v2.dart             # SSL management API ✅
│   ├── system_group_v2.dart    # System group API ✅
│   ├── task_log_v2.dart        # Task log API ✅
│   ├── terminal_v2.dart        # Terminal API ✅
│   ├── toolbox_v2.dart         # Toolbox API ✅
│   ├── update_v2.dart          # Update management API ✅
│   ├── user_v2.dart            # User management API ✅
│   ├── website_v2.dart         # Website management API ✅
│   └── website_group_v2.dart   # Website group API ✅
├── core/                # Core functionality
│   ├── config/         # Application configuration
│   │   ├── api_constants.dart    # API constants and paths ✅
│   │   ├── api_config.dart       # API configuration management ✅
│   │   └── logger_config.dart    # Logger configuration ✅
│   ├── network/        # Networking layer
│   │   ├── dio_client.dart       # Dio HTTP client wrapper ✅
│   │   ├── network_exceptions.dart # Custom exception types ✅
│   │   └── interceptors/         # Request interceptors
│   │       ├── auth_interceptor.dart   # 1Panel authentication ✅
│   │       ├── logging_interceptor.dart # Request/response logging ✅
│   │       ├── retry_interceptor.dart   # Automatic retry ✅
│   │       └── business_response_interceptor.dart # Business logic handling ✅
│   ├── services/       # Core services
│   │   └── logger/
│   │       ├── logger_service.dart  # Unified logging with IP masking ✅
│   │       ├── log_file_manager_service.dart # Log file management ✅
│   │       └── log_preferences_service.dart  # Log preferences ✅
│   └── i18n/           # Internationalization
│       └── app_localizations.dart   # Localizations ✅
├── data/               # Data layer
│   ├── panels/         # Panel adapters and registry (1Panel, DPanel)
│   └── models/         # Strong-typed data models (141 files)
│       ├── common_models.dart       # Shared models ✅
│       ├── ai_models.dart           # AI management models ✅
│       ├── app_models.dart          # Application models ✅
│       ├── auth_models.dart         # Authentication models ✅
│       ├── backup_account_models.dart # Backup models ✅
│       ├── container_models.dart    # Container models ✅
│       ├── cronjob_models.dart      # Cronjob models ✅
│       ├── dashboard_models.dart    # Dashboard models ✅
│       ├── database_models.dart     # Database models ✅
│       ├── file_models.dart         # File management models ✅
│       ├── host_models.dart         # Host management models ✅
│       ├── logs_models.dart         # Logging system models ✅
│       ├── system_group_models.dart # System group models ✅
│       └── ... (64 other model files) # Complete model coverage
├── features/           # 32 feature modules
│   ├── ai/             # AI management (Ollama, MCP servers, agents)
│   ├── apps/           # App store management
│   ├── auth/           # Authentication
│   ├── backups/        # Backup & restore
│   ├── commands/       # Command management
│   ├── containers/     # Docker container management
│   ├── cronjobs/       # Scheduled tasks
│   ├── dashboard/      # Dashboard
│   ├── databases/      # Database management
│   ├── files/          # File management
│   ├── firewall/       # Firewall management
│   ├── group/          # Group management
│   ├── groups/         # Groups management
│   ├── host_assets/    # Host asset management
│   ├── logs/           # Log center
│   ├── monitoring/     # Monitoring panel
│   ├── onboarding/     # Onboarding guide
│   ├── openresty/      # OpenResty management
│   ├── operations/     # Operations
│   ├── operations_center/ # Operations center
│   ├── orchestration/  # Docker Compose orchestration
│   ├── processes/      # Process management
│   ├── runtimes/       # Runtime management
│   ├── script_library/ # Script library
│   ├── security/       # App security lock
│   ├── security_gateway/ # Security gateway
│   ├── server/         # Server management
│   ├── settings/       # System settings
│   ├── shell/          # App shell & navigation
│   ├── ssh/            # SSH management
│   ├── terminal/       # Terminal workbench
│   ├── toolbox/        # Toolbox
│   └── websites/       # Website management
├── shared/             # Shared components & constants
│   ├── constants/      # App constants
│   ├── widgets/        # Reusable UI components
│   └── security_gateway/ # Security gateway shared layer
└── main.dart           # Application entry point
```

## 🔧 Development

### Common Commands

```bash
# Install dependencies
flutter pub get

# Run the app in debug mode
flutter run

# Run the app in release mode
flutter run --release

# Run tests
flutter test

# Analyze code for issues
flutter analyze

# Build for production
flutter build apk --release
flutter build appbundle
```

### Code Generation

The project uses Dio for typed API clients. After modifying JSON model definitions, run:

```bash
flutter packages pub run build_runner build
```

### HarmonyOS Build

HarmonyOS builds use a separate Flutter-OH SDK (current baseline `3.44.9+ohos-1.0.0`) alongside the official Flutter `3.44.9`. Contributors need Flutter-OH 3.44.9 and DevEco Studio 26.0.0 Release, with `DEVECO_SDK_HOME` and the `hvigorw`, `ohpm`, `node`, `hdc` paths configured. Full steps are in `docs/development/harmonyos_build_and_sideload.md` (section "参与开发的 HarmonyOS 环境准备").

- Keep the official `flutter` for Android, iOS, macOS, Windows, Linux and web; use the Flutter-OH binary for HarmonyOS builds, runs and troubleshooting. `hflutter` is a local shell wrapper equivalent to `<Flutter-OH>/bin/flutter`.
- After the first build or any SDK version switch:

```bash
export DEVECO_SDK_HOME="<DevEco>/Contents/sdk"
export PATH="<DevEco>/Contents/tools/hvigor/bin:<DevEco>/Contents/tools/ohpm/bin:<DevEco>/Contents/tools/node/bin:<DevEco>/Contents/sdk/default/openharmony/toolchains:$PATH"
hflutter precache --ohos
hflutter pub get
hflutter build hap --debug --no-codesign
```

- Run `hflutter pub get` before every HarmonyOS build. The two SDKs overwrite each other's `package_config.json` and `.dart_tool`, and mixing them points the framework at the other SDK.
- `ohos/local.properties` must point `flutter.sdk`, `hwsdk.dir` and `nodejs.dir` at local paths; the file is local-only and not distributed with the repository.
- If the Flutter-OH remote has no release tag for the checked-out commit, `flutter --version` derives a version from the nearest tag. Create a matching local tag on the SDK HEAD, delete `bin/cache/flutter.version.json` and the repository-root `version` file, then let the tool regenerate them.
- `pubspec_overrides.yaml` pins `wakelock_plus: 1.4.0` and routes `device_info_plus`, `chewie`, `xterm` and `url_launcher_ohos` to the cross-SDK compatible copies under `third_party/patched_packages`.
- Flutter SIG version line and reference documents: `docs/development/harmonyos_build_and_sideload.md`, plus the sample and documentation repository `https://gitcode.com/CPF-Flutter/flutter_samples`.

### Logging

The app uses a comprehensive logging system with `appLogger`. Logs are:
- **Filtered** by build mode (verbose in debug, minimal in release)
- **Categorized** by package for easy filtering
- **Structured** with proper formatting and context

## 📝 Development Notes

### Network Requests

All network requests go through the shared Dio client:
- **Automatic retry** (3 attempts with exponential backoff)
- **Error handling** with custom exception types
- **Request logging** (debug mode only)
- **1Panel authentication** with automatic HMAC-SHA256 signatures and `1Panel-Token` / `1Panel-Timestamp` headers
- **DPanel session** with account login and `X-DPanel-Authorization` on later requests
- **API Path Management** with automatic `/api/v2` prefix handling for 1Panel

### API Integration

1Panel uses the V2 API and DPanel uses its panel API; `PanelRegistry` keeps the two apart:
- **Type-safe clients** implemented with Dio
- **1Panel authentication**:
  - Signature: `HMAC-SHA256(apiKey, "1panel:" + timestamp)`
  - Automatic timestamp and signature headers (`1Panel-Token`, `1Panel-Timestamp`)
  - **API Path Prefix**: All endpoints use `/api/v2` prefix
- **DPanel authentication**:
  - Account login returns an `accessToken`
  - Optional safety entrance cookie and TOTP
  - Later requests use `X-DPanel-Authorization: Bearer <token>`
- **Comprehensive error handling** for network issues
- **Multi-server support** for managing multiple 1Panel and DPanel instances

### 1Panel Authentication Flow

1. **Request Preparation**: Each API request automatically includes:
   - `1Panel-Token`: HMAC-SHA256 signature
   - `1Panel-Timestamp`: Current timestamp in **seconds**
   - `Content-Type`: `application/json`
   - `Accept`: `application/json`
   - `User-Agent`: `1Panel-Flutter-App/1.0.0`

2. **Signature Generation**:
   ```dart
   import 'dart:convert';
   import 'package:crypto/crypto.dart';

   final message = '1panel:$timestamp';
   final token = Hmac(sha256, utf8.encode(apiKey))
       .convert(utf8.encode(message))
       .toString();
   ```

3. **API Path Structure**: All endpoints use `/api/v2` prefix:
   ```dart
   // Example: /api/v2/ai/ollama/model
   final fullPath = '/api/v2$endpoint';
   ```

4. **Automatic Header Injection**: All required headers are automatically added to every request

### Code Quality

- **No print statements**: Uses the unified logging system
- **Type safety**: Dio-based API clients
- **Error handling**: Comprehensive exception handling
- **Testing**: Mockito for testing network operations
- **Code organization**: Clean architecture with clear separation of concerns

## 📄 Documentation

### User Documentation
- [Deployment Guide](docs/en/DEPLOY.md) - Build and deploy the app
- [User Guide](docs/en/GUIDE.md) - Complete user manual
- [Testing Guide](docs/en/TESTING.md) - Testing documentation
- [Privacy Policy](docs/PRIVACY_POLICY.md)
- [Terms of Service](docs/TERMS_OF_SERVICE.md)
- [Logging Policy](docs/LOGGING_POLICY.md)
- [Third-Party Licenses](THIRD_PARTY_LICENSES.md)
- [Security Policy](SECURITY.md)
- [Contributing Guide](CONTRIBUTING.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)

### API Documentation
- [1Panel V2 API Specification](docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json) - Swagger/OpenAPI specification from the 1Panel submodule

### Development Documentation
- [Development Docs](docs/development/)

## 🤝 Contributing

1. Follow the established code conventions
2. Use the unified logging system (no print statements)
3. Write tests for new features
4. Update documentation as needed
5. Follow the clean architecture principles

## 📄 License

This project is licensed under the **GNU General Public License v3.0 (GPL-3.0)**.

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)

### What does GPL-3.0 mean?

- ✅ **Free to use** - Use this software for any purpose
- ✅ **Free to study** - Access and study the source code
- ✅ **Free to share** - Redistribute copies of the software
- ✅ **Free to modify** - Modify and distribute your modifications
- ⚠️ **Must disclose source** - If you distribute this software or derivatives, you must provide the source code
- ⚠️ **Same license** - Derivative works must be licensed under GPL-3.0
- ⚠️ **State changes** - You must document changes you make to the software

See [LICENSE](LICENSE) for the full license text.

## 🔗 Related Projects

- [1Panel Server](https://github.com/1Panel-dev/1Panel) - The 1Panel server
- [DPanel](https://github.com/donknap/dpanel) - A lightweight Docker management panel
- [Dio HTTP Client](https://github.com/cfug/dio) - The HTTP client library we use
- [Flutter](https://flutter.dev/) - The UI framework
