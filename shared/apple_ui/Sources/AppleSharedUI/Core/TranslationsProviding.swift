import SwiftUI

/// 文案查询接口：各平台 target 用自身 TranslationsManager 实现。
public protocol TranslationsProviding: AnyObject {
    func get(_ key: String, fallback: String?) -> String
}

private struct TranslationsProviderKey: EnvironmentKey {
    static let defaultValue: (any TranslationsProviding)? = nil
}

public extension EnvironmentValues {
    /// 由各平台根视图注入，共享组件据此读取本地化文案。
    var translationsProvider: (any TranslationsProviding)? {
        get { self[TranslationsProviderKey.self] }
        set { self[TranslationsProviderKey.self] = newValue }
    }
}

/// Apple 原生界面双语兜底字典：补齐尚未下发至 ARB 的共享与原生独有词条。
public enum AppleBilingualStrings {
    public static func value(for key: String, isChinese: Bool) -> String? {
        guard let pair = entries[key] else { return nil }
        return isChinese ? pair.zh : pair.en
    }

    public static func isChinese(using provider: (any TranslationsProviding)?) -> Bool {
        if let provider {
            let probe = provider.get("navSettings", fallback: "Settings")
            return probe.unicodeScalars.contains { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
        }
        let stored = UserDefaults.standard.string(forKey: "flutter.app_locale") ?? "system"
        if stored == "zh" { return true }
        if stored == "en" { return false }
        return Locale.preferredLanguages.first?.hasPrefix("zh") == true
    }

    public static func resolve(
        _ key: String,
        fallback: String,
        using provider: (any TranslationsProviding)?
    ) -> String {
        if let provider {
            return provider.get(key, fallback: fallback)
        }
        return value(for: key, isChinese: isChinese(using: nil)) ?? fallback
    }

    /// 把常见英文通道报错映射为当前界面语言的可读提示，未命中时保留原文。
    public static func localizeError(
        _ raw: String,
        using provider: (any TranslationsProviding)?
    ) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return raw }
        let lower = trimmed.lowercased()
        if lower.contains("saved credential for this connection is missing") {
            return resolve("errorSavedCredentialMissing", fallback: trimmed, using: provider)
        }
        if lower.contains("data channel not initialized") {
            return resolve("errorDataChannelUnavailable", fallback: trimmed, using: provider)
        }
        if lower.contains("method not implemented") {
            return resolve("errorMethodNotImplemented", fallback: trimmed, using: provider)
        }
        if lower.contains("no server")
            || lower.contains("server is not configured")
            || lower.contains("active server is missing") {
            return resolve("errorNoActiveServer", fallback: trimmed, using: provider)
        }
        if lower.contains("connection refused")
            || lower.contains("failed to connect")
            || lower.contains("network is unreachable") {
            return resolve("errorNetworkUnreachable", fallback: trimmed, using: provider)
        }
        if lower.contains("timed out") || lower.contains("timeout") {
            return resolve("errorRequestTimeout", fallback: trimmed, using: provider)
        }
        if lower.contains("invalid url")
            || lower.contains("invalid address")
            || lower.contains("must be a valid url")
            || lower.contains("invalid argument (baseurl)") {
            return resolve("errorInvalidServerUrl", fallback: trimmed, using: provider)
        }
        return trimmed
    }

    /// 诊断包隐私说明本地化：中文界面下替换 Dart 侧返回的英文默认隐私声明。
    public static func localizePrivacyNotice(
        _ raw: String,
        using provider: (any TranslationsProviding)?
    ) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let localizedDefault = resolve(
            "sanitizedDiagPrivacyNotice",
            fallback: "Diagnostic bundles are sanitized before preview and export. Credentials, API keys, tokens, passwords, and unrelated app settings are excluded.",
            using: provider
        )
        guard !trimmed.isEmpty else { return localizedDefault }
        if isChinese(using: provider),
           trimmed.lowercased().hasPrefix("privacy notice") {
            return localizedDefault
        }
        return trimmed
    }

    private static let entries: [String: (zh: String, en: String)] = [
        // 侧栏与模块入口
        "securityGatewayTitle": ("安全网关", "Security Gateway"),
        "operationsCenterTitle": ("运维中心", "Operations Center"),
        "serverModuleCommand": ("命令库", "Commands"),
        "serverModuleScriptLibrary": ("脚本库", "Script Library"),
        "commandsAndScriptsTitle": ("命令与脚本", "Commands & Scripts"),
        "commandContentLabel": ("命令内容", "Command"),
        "commandCreateTitle": ("新建命令", "New Command"),
        "commandEditTitle": ("编辑命令", "Edit Command"),
        "commandEmptyTitle": ("暂无命令", "No commands"),
        "commonGroup": ("分组", "Group"),
        "groupCreateTitle": ("新建分组", "New Group"),
        "commonDeleteSuccess": ("已删除", "Deleted"),
        "commonOpenedInBrowser": ("已在浏览器中打开", "Opened in browser"),
        "commonSend": ("发送", "Send"),
        "commonSync": ("同步", "Sync"),
        "commonSystem": ("系统", "System"),
        "commonUnknown": ("未知", "Unknown"),
        "commonMinutesShort": ("分钟", "min"),
        "invalidCommandsResponse": ("命令列表响应格式异常", "Invalid commands response"),
        "invalidScriptsResponse": ("脚本列表响应格式异常", "Invalid scripts response"),
        "invalidGatewayResponse": ("安全网关响应格式异常", "Invalid gateway response"),

        // 安全网关与 MFA
        "securityAdvancedTitle": ("安全工具", "Security Tools"),
        "securityGatewayOverviewTitle": ("网关状态", "Gateway Status"),
        "securityGatewayCertsTitle": ("证书列表", "Certificates"),
        "securityGatewayExpiringCerts": ("即将过期证书", "Expiring Certificates"),
        "securityGatewayRisksTitle": ("风险提示", "Risks"),
        "securityGatewaySnapshotsTitle": ("最近快照", "Recent Snapshots"),
        "securityGatewayRollbackAction": ("回滚最新快照", "Rollback Latest Snapshot"),
        "securityGatewayRollbackConfirm": ("确认回滚最新的网关配置吗？", "Rollback latest gateway configuration?"),
        "securityMfaTitle": ("面板 MFA 状态", "Panel MFA Status"),
        "securityMfaDescription": ("请在 1Panel Web 控制台管理 MFA（多因素认证）和账号验证设置。", "Manage MFA (two-factor authentication) and account verification inside your 1Panel web console."),
        "securityMfaEntranceSectionTitle": ("面板入口", "Panel Entrance"),
        "securityMfaOpenAction": ("打开面板安全设置", "Open Panel Security Settings"),
        "securityMfaEnabledLabel": ("已启用 MFA", "MFA Enabled"),
        "securityMfaSessionRequired": ("需要会话登录", "Requires Session Login"),
        "securityMfaInterval": ("动态码周期", "Code Interval"),
        "securityMfaRefreshAction": ("刷新 MFA 状态", "Refresh MFA Status"),
        "settingsSecurityEntrance": ("安全入口", "Security Entrance"),

        // 主机诊断
        "hostDiagnosticsOptionsTitle": ("选项", "Options"),
        "hostDiagnosticsIncludeGoroutines": ("包含 Goroutine 快照", "Include Goroutine Snapshot"),
        "hostDiagnosticsSummaryTitle": ("诊断摘要", "Diagnostics Summary"),
        "hostDiagnosticsEmptySummary": ("暂无诊断摘要数据。", "No diagnostic summary available."),
        "hostDiagnosticsProfileTitle": ("运行时分析", "Runtime Profile"),
        "hostDiagnosticsCaptureCpu": ("采集 CPU Profile（10 秒）", "Capture CPU Profile (10s)"),
        "hostDiagnosticsCaptureHeap": ("采集 Heap Profile", "Capture Heap Profile"),
        "hostDiagnosticsGoroutinesTitle": ("Goroutines", "Goroutines"),
        "hostDiagnosticsNoGoroutines": ("未返回 Goroutine 快照。", "No goroutine snapshot returned."),

        // 存储透明化
        "storageTransparencyTitle": ("存储与缓存", "Storage & Cache"),
        "storageTransparencySubtitle": ("5 大存储分区、命中率与一键清理", "5 storage partitions, hit rate, and one-tap cleanup"),
        "storageOverviewTitle": ("概览", "Overview"),
        "storageTotalUsageLabel": ("本地总占用", "Total Local Usage"),
        "storagePartitionCountLabel": ("分区数量", "Partitions"),
        "storageUpdatedAtLabel": ("更新时间", "Updated"),
        "storageVaultIsolationNotice": ("服务器 API Key、令牌与密码均隔离保存在加密凭据保险库中，不会参与缓存清理或诊断导出。", "Server API keys, tokens, and passwords are isolated inside the encrypted credential vault and are never included in cache cleanup or diagnostic exports."),
        "storageMemoryCacheTitle": ("内存查询缓存", "Memory Query Cache"),
        "storageMemoryHitRate": ("命中率", "Hit Rate"),
        "storageMemoryHitsMisses": ("命中 / 未命中", "Hits / Misses"),
        "storageMemoryCoalesced": ("并发合并请求", "Concurrent Coalesced"),
        "storageMemoryInFlight": ("进行中请求", "In-Flight Requests"),
        "storageMemoryEntries": ("缓存条目数", "Cached Entries"),
        "storageMemoryBytes": ("内存占用", "Memory Footprint"),
        "storageQuickCleanupTitle": ("一键清理", "One-Tap Cleanup"),
        "storageClearMemoryAction": ("清理内存查询缓存", "Clear Memory Query Cache"),
        "storageClearLogsAction": ("清理诊断日志", "Clear Diagnostic Logs"),
        "storageClearTempAction": ("清理临时缓存", "Clear Temporary Cache"),
        "storageClearMemoryConfirm": ("确定要清理内存查询缓存吗？", "Clear memory query cache?"),
        "storageClearLogsConfirm": ("确定要清理诊断日志与错误记录吗？", "Clear diagnostic logs and error ring?"),
        "storageClearTempConfirm": ("确定要清理临时缓存文件吗？", "Clear temporary cache files?"),
        "storageMemoryCleared": ("内存查询缓存已清理", "Memory query cache cleared"),
        "storageLogsCleared": ("诊断日志已清理", "Diagnostic logs cleared"),
        "storageTempCleared": ("已清理", "Cleared"),
        "storageLastClearedLabel": ("上次临时缓存清理", "Last Temp Cleanup"),
        "storagePartitionsTitle": ("存储分区", "Storage Partitions"),
        "storageFilesUnit": ("个文件", "files"),
        "storageBadgeEncrypted": ("已加密", "Encrypted"),
        "storageBadgeClearable": ("可清理", "Clearable"),
        "storageBadgeExportable": ("可导出", "Exportable"),
        "storageBadgeDiagIncluded": ("包含于诊断", "In Diagnostics"),
        "storagePartitionVaultTitle": ("凭据保险库", "Credential Vault"),
        "storagePartitionVaultDesc": ("隔离保存在系统安全存储中，不会随诊断包导出。", "Isolated in system secure storage. Never exported in diagnostic bundles."),
        "storagePartitionMemoryTitle": ("内存查询缓存", "Memory Query Cache"),
        "storagePartitionMemoryDesc": ("内存响应缓存，支持实时命中率统计与并发请求合并。", "In-memory response cache with live hit rate and concurrent request coalescing."),
        "storagePartitionLogsTitle": ("诊断日志", "Diagnostic Logs"),
        "storagePartitionLogsDesc": ("用于问题排查与脱敏导出的本地日志。", "Local sanitized logs used for troubleshooting and issue export."),
        "storagePartitionTempTitle": ("临时与缓存文件", "Temporary & Cache Files"),
        "storagePartitionTempDesc": ("可安全清理的临时文件与磁盘缓存。", "Temporary files and disk cache that can be safely cleared."),
        "storagePartitionSettingsTitle": ("应用设置与偏好", "App Settings & Preferences"),
        "storagePartitionSettingsDesc": ("本地界面、主题等非敏感应用偏好设置。", "Local interface, theme, and non-sensitive app preferences."),

        // 脱敏诊断导出
        "sanitizedDiagTitle": ("诊断导出", "Diagnostic Export"),
        "sanitizedDiagSubtitle": ("脱敏错误记录、操作轨迹、预览与导出", "Sanitized error ring, breadcrumbs, preview and export"),
        "sanitizedDiagSummaryTitle": ("诊断摘要", "Diagnostics Summary"),
        "sanitizedDiagLatestErrorId": ("最新错误编号", "Latest Error ID"),
        "sanitizedDiagCopyErrorId": ("复制最新错误编号", "Copy Latest Error ID"),
        "sanitizedDiagErrorRing": ("错误记录", "Error Ring"),
        "sanitizedDiagBreadcrumbs": ("操作轨迹", "Operation Breadcrumbs"),
        "sanitizedDiagActionsTitle": ("导出与隐私", "Export & Privacy"),
        "sanitizedDiagFormatLabel": ("导出格式", "Export Format"),
        "sanitizedDiagFormatHuman": ("易读文本", "Human Readable"),
        "sanitizedDiagFormatAgent": ("结构化（AI Agent）", "Structured (AI Agent)"),
        "sanitizedDiagPrivacyNotice": ("诊断包在预览与导出前会执行脱敏处理，凭据、API Key、令牌、密码及无关设置不会包含在内。", "Diagnostic bundles are sanitized before preview and export. Credentials, API keys, tokens, passwords, and unrelated app settings are excluded."),
        "sanitizedDiagExportAction": ("导出脱敏诊断包", "Export Sanitized Bundle"),
        "sanitizedDiagExportSuccess": ("脱敏诊断包已导出", "Diagnostic bundle exported"),
        "sanitizedDiagLastExport": ("上次导出", "Last Export"),
        "sanitizedDiagRecentErrors": ("脱敏错误记录", "Sanitized Error Ring"),
        "sanitizedDiagPreviewTitle": ("脱敏诊断包预览", "Sanitized Bundle Preview"),
        "sanitizedDiagPreviewEmpty": ("暂无可用的脱敏日志条目。", "No sanitized log entries available yet."),
        "sanitizedDiagCopyPreview": ("复制预览内容", "Copy Preview"),
        "settingsLogLevel": ("日志级别", "Log Level"),

        // 应用锁与更新
        "appLockAndMfaTitle": ("应用锁与 MFA", "App Lock & MFA"),
        "appLockAndMfaSubtitle": ("统一管理本地锁定策略与面板 MFA 状态", "Unified lock controls and panel MFA status"),
        "appLockSettingsTitle": ("应用锁策略", "App Lock Policy"),
        "appLockSettingsSubtitle": ("配置自动锁定延时与受保护模块", "Configure auto-lock timeout and protected modules"),
        "appLockBehaviorTitle": ("锁定策略", "Lock Policy"),
        "appLockLockOnOpen": ("启动应用时锁定", "Lock on app open"),
        "appLockRelockTimeout": ("自动锁定延时", "Auto-lock delay"),
        "appLockImmediately": ("立即锁定", "Immediately"),
        "appLockProtectedModulesTitle": ("受保护模块", "Protected Modules"),
        "appLockStatusLabel": ("会话状态", "Session"),
        "appLockUnlocked": ("已解锁", "Unlocked"),
        "appLockLocked": ("已锁定", "Locked"),
        "appUpdateAvailableShort": ("有可用更新", "Update Available"),
        "appUpdateCheckSubtitle": ("查看最新版本与更新说明", "Inspect latest version and release notes"),
        "appUpdateIdleHint": ("点击立即检查以查询最新版本。", "Tap Check Now to query the latest release."),
        "appUpdateOpenRelease": ("打开发布页面", "Open Release Page"),
        "appUpdateQuickCheck": ("快速检查更新", "Quick Update Check"),
        "appUpdateReleaseNotes": ("更新说明", "Release Notes"),
        "appUpdateStatusTitle": ("版本状态", "Version Status"),
        "appUpdateChecking": ("正在检查更新…", "Checking for updates..."),
        "appUpdateCurrentVersion": ("当前版本", "Current Version"),
        "appUpdateLatestVersion": ("最新版本", "Latest Version"),

        // API 探测
        "apiProbeTitle": ("API 探测", "API Probe"),
        "apiProbeSubtitle": ("检测面板连通性与响应耗时", "Verify panel reachability and latency"),
        "apiProbeTargetTitle": ("探测目标", "Probe Target"),
        "apiProbeServerIdLabel": ("服务器 ID（可选）", "Server ID (optional)"),
        "serverUrlLabel": ("面板地址（可选）", "Panel URL (optional)"),
        "serverApiKeyLabel": ("API Key（可选）", "API Key (optional)"),
        "apiProbePanelType": ("面板类型", "Panel Type"),
        "apiProbeAllowInsecureTls": ("允许自签名 TLS 证书", "Allow self-signed TLS"),
        "apiProbeAction": ("执行 API 探测", "Run API Probe"),
        "apiProbeRunning": ("正在探测…", "Probing..."),
        "apiProbeResultTitle": ("探测结果", "Result"),
        "apiProbeSuccess": ("可访问", "Reachable"),
        "apiProbeFailed": ("失败", "Failed"),
        "apiProbeLatency": ("响应耗时", "Response Time"),

        // 设置与关于
        "settingsStoragePolicy": ("缓存与下载", "Cache & Downloads"),
        "settingsStoragePolicySubtitle": ("缓存策略、容量上限与下载目录", "Cache strategy, limits and download folder"),
        "appInfoBuild": ("构建号", "Build"),
        "aboutWebsite": ("官方网站", "Website"),
        "aboutGithubRepo": ("GitHub 仓库", "GitHub Repository"),
        "aboutOpenSourceNotice": ("KenPanel 基于 GPL-3.0 协议开源", "KenPanel is open source under GPL-3.0"),

        // 磁盘提示
        "toolboxDiskDependenciesMissing": ("当前主机未安装分区工具，无法执行磁盘分区操作。", "Partition tools are not installed on this host. Disk partitioning actions are unavailable."),

        // 通道错误与通用状态
        "errorSavedCredentialMissing": ("当前连接缺少已保存的凭据，请打开服务器设置并重新输入 API Key。", "Saved credential for this connection is missing. Open the server and enter the API key again."),
        "errorDataChannelUnavailable": ("数据通道尚未就绪，请稍后重试。", "Data channel is not initialized yet. Please try again."),
        "errorMethodNotImplemented": ("当前客户端暂不支持该操作。", "This operation is not supported in the current build."),
        "errorNoActiveServer": ("尚未选择或配置可用服务器，请先添加并连接服务器。", "No active server configured. Add and connect a server first."),
        "errorNetworkUnreachable": ("无法连接到目标服务器，请检查网络与地址。", "Unable to reach the server. Check your network and address."),
        "errorRequestTimeout": ("请求超时，请检查网络连接或服务器响应状态。", "Request timed out. Check your network or server status."),
        "errorInvalidServerUrl": ("服务器地址格式无效，请检查协议与主机名。", "Invalid server URL. Check the scheme and hostname."),
        "commonLoadFailedTitle": ("加载失败", "Failed to load"),
        "commonRetry": ("重试", "Retry"),
        "commonYes": ("是", "Yes"),
        "commonNo": ("否", "No"),
        "commonUsername": ("用户名", "Username"),
        "commonStatus": ("状态", "Status"),
        "commonClear": ("清理", "Clear"),
        "commonCopy": ("复制", "Copy"),
        "commonCopied": ("已复制", "Copied"),
        "commonRefresh": ("刷新", "Refresh"),
        "commonCancel": ("取消", "Cancel"),
        "commonOperationSuccess": ("操作成功", "Operation succeeded"),
        "commonOperationFailed": ("操作失败", "Operation failed"),
        "commonDeleteFailed": ("删除失败", "Delete failed"),
        "commonSaveFailed": ("保存失败", "Save failed"),
        "commonSaveSuccess": ("已保存", "Saved"),
        "systemSettingsEnabled": ("已启用", "Enabled"),
        "systemSettingsDisabled": ("禁用", "Disabled"),
    ]
}
