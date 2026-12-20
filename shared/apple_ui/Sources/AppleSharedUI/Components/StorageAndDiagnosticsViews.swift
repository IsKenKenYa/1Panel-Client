import SwiftUI

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

private func copyTextToClipboard(_ text: String) {
    #if os(iOS)
    UIPasteboard.general.string = text
    #elseif os(macOS)
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
    #endif
}

private func partitionDisplayInfo(id: String, t: (String, String) -> String) -> (title: String, icon: String, desc: String) {
    let lower = id.lowercased()
    if lower.contains("vault") || lower.contains("credential") || lower.contains("keychain") || lower.contains("secure") {
        return (
            t("storagePartitionVaultTitle", "Credential Vault"),
            "lock.shield",
            t("storagePartitionVaultDesc", "Isolated in system secure storage. Never exported in diagnostic bundles.")
        )
    }
    if lower.contains("memory") || (lower.contains("cache") && !lower.contains("temp") && !lower.contains("disk")) {
        return (
            t("storagePartitionMemoryTitle", "Memory Query Cache"),
            "memorychip",
            t("storagePartitionMemoryDesc", "In-memory response cache with live hit rate and concurrent request coalescing.")
        )
    }
    if lower.contains("log") || lower.contains("diag") {
        return (
            t("storagePartitionLogsTitle", "Diagnostic Logs"),
            "doc.text.magnifyingglass",
            t("storagePartitionLogsDesc", "Local sanitized logs used for troubleshooting and issue export.")
        )
    }
    if lower.contains("temp") || lower.contains("download") {
        return (
            t("storagePartitionTempTitle", "Temporary & Cache Files"),
            "internaldrive",
            t("storagePartitionTempDesc", "Temporary files and disk cache that can be safely cleared.")
        )
    }
    return (
        t("storagePartitionSettingsTitle", "App Settings & Preferences"),
        "gearshape.2",
        t("storagePartitionSettingsDesc", "Local interface, theme, and non-sensitive app preferences.")
    )
}

/// 存储与缓存透明化中心：展示 5 大分区真实字节数、脱敏路径、凭据保险库隔离说明与一键清理。
public struct StorageTransparencyView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: StorageTransparencyStore
    @State private var pendingAction: ClearAction?
    @State private var notice: String?

    private enum ClearAction: Identifiable {
        case memoryCache
        case diagnosticLogs
        case tempCache

        var id: String {
            switch self {
            case .memoryCache: return "memory"
            case .diagnosticLogs: return "logs"
            case .tempCache: return "temp"
            }
        }
    }

    public init(channel: any DataChannel) {
        _store = StateObject(wrappedValue: StorageTransparencyStore(channel: channel))
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        Group {
            if store.isLoading && store.summary.partitions.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.summary.partitions.isEmpty {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await store.load() }
                }
            } else {
                listContent
            }
        }
        .navigationTitle(t("storageTransparencyTitle", "Storage & Cache"))
        #if os(iOS)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await store.load() }
                } label: {
                    Label(t("commonRefresh", "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading || store.isMutating)
                .accessibilityLabel(t("commonRefresh", "Refresh"))
            }
        }
        #endif
        .confirmationDialog(
            confirmTitle,
            isPresented: Binding(get: { pendingAction != nil }, set: { if !$0 { pendingAction = nil } }),
            titleVisibility: .visible
        ) {
            if let action = pendingAction {
                Button(t("commonClear", "Clear"), role: .destructive) {
                    pendingAction = nil
                    Task { await perform(action) }
                }
            }
            Button(t("commonCancel", "Cancel"), role: .cancel) {
                pendingAction = nil
            }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }

    private var confirmTitle: String {
        switch pendingAction {
        case .memoryCache:
            return t("storageClearMemoryConfirm", "Clear memory query cache?")
        case .diagnosticLogs:
            return t("storageClearLogsConfirm", "Clear diagnostic logs and error ring?")
        case .tempCache:
            return t("storageClearTempConfirm", "Clear temporary cache files?")
        case nil:
            return ""
        }
    }

    private func perform(_ action: ClearAction) async {
        switch action {
        case .memoryCache:
            if await store.clearMemoryQueryCache(resetStats: false) {
                $notice.showOperationNotice(t("storageMemoryCleared", "Memory query cache cleared"))
            }
        case .diagnosticLogs:
            if await store.clearDiagnosticLogs(clearMemoryRing: true) {
                $notice.showOperationNotice(t("storageLogsCleared", "Diagnostic logs cleared"))
            }
        case .tempCache:
            if let bytes = await store.clearTempCache() {
                $notice.showOperationNotice("\(t("storageTempCleared", "Cleared")) \(dpFormatBytes(bytes))")
            }
        }
    }

    private var listContent: some View {
        List {
            Section {
                InfoLine(
                    label: t("storageTotalUsageLabel", "Total Local Usage"),
                    value: dpFormatBytes(store.summary.totalBytes)
                )
                InfoLine(
                    label: t("storagePartitionCountLabel", "Partitions"),
                    value: "\(store.summary.partitions.count)"
                )
                if !store.summary.generatedAt.isEmpty {
                    InfoLine(
                        label: t("storageUpdatedAtLabel", "Updated"),
                        value: store.summary.generatedAt
                    )
                }
                HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(SemanticColors.success)
                        .accessibilityHidden(true)
                    Text(t(
                        "storageVaultIsolationNotice",
                        "Server API keys, tokens, and passwords are isolated inside the encrypted credential vault and are never included in cache cleanup or diagnostic exports."
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, SemanticColors.spacingXs / 2)
            } header: {
                HStack {
                    Text(t("storageOverviewTitle", "Overview"))
                    #if os(macOS)
                    Spacer()
                    Button {
                        Task { await store.load() }
                    } label: {
                        Label(t("commonRefresh", "Refresh"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.borderless)
                    .disabled(store.isLoading || store.isMutating)
                    .accessibilityLabel(t("commonRefresh", "Refresh"))
                    #endif
                }
            }

            Section {
                InfoLine(
                    label: t("storageMemoryHitRate", "Hit Rate"),
                    value: store.memoryStats.hitRatePercentText
                )
                InfoLine(
                    label: t("storageMemoryHitsMisses", "Hits / Misses"),
                    value: "\(store.memoryStats.hitCount) / \(store.memoryStats.missCount)"
                )
                InfoLine(
                    label: t("storageMemoryCoalesced", "Concurrent Coalesced"),
                    value: "\(store.memoryStats.coalescedCount)"
                )
                InfoLine(
                    label: t("storageMemoryInFlight", "In-Flight Requests"),
                    value: "\(store.memoryStats.inFlightCount)"
                )
                InfoLine(
                    label: t("storageMemoryEntries", "Cached Entries"),
                    value: "\(store.memoryStats.entryCount)"
                )
                if store.memoryStats.totalBytes > 0 {
                    InfoLine(
                        label: t("storageMemoryBytes", "Memory Footprint"),
                        value: dpFormatBytes(store.memoryStats.totalBytes)
                    )
                }
            } header: {
                Text(t("storageMemoryCacheTitle", "Memory Query Cache"))
            }

            Section {
                Button(role: .destructive) {
                    pendingAction = .memoryCache
                } label: {
                    Label(t("storageClearMemoryAction", "Clear Memory Query Cache"), systemImage: "memorychip")
                }
                .disabled(store.isMutating)
                .accessibilityLabel(t("storageClearMemoryAction", "Clear Memory Query Cache"))

                Button(role: .destructive) {
                    pendingAction = .diagnosticLogs
                } label: {
                    Label(t("storageClearLogsAction", "Clear Diagnostic Logs"), systemImage: "trash")
                }
                .disabled(store.isMutating)
                .accessibilityLabel(t("storageClearLogsAction", "Clear Diagnostic Logs"))

                Button(role: .destructive) {
                    pendingAction = .tempCache
                } label: {
                    Label(t("storageClearTempAction", "Clear Temporary Cache"), systemImage: "trash")
                }
                .disabled(store.isMutating)
                .accessibilityLabel(t("storageClearTempAction", "Clear Temporary Cache"))

                if let cleared = store.lastClearedTempBytes {
                    InfoLine(
                        label: t("storageLastClearedLabel", "Last Temp Cleanup"),
                        value: dpFormatBytes(cleared)
                    )
                }
            } header: {
                Text(t("storageQuickCleanupTitle", "One-Tap Cleanup"))
            }

            Section {
                ForEach(store.summary.partitions) { partition in
                    partitionRow(partition)
                }
            } header: {
                Text(t("storagePartitionsTitle", "Storage Partitions"))
            }

            if let errorMessage = store.errorMessage {
                Section {
                    Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                        .font(.caption)
                        .foregroundStyle(SemanticColors.danger)
                }
            }

            Color.clear
                .frame(height: 0)
                .padding(.bottom, 20)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .accessibilityHidden(true)
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .refreshable { await store.load() }
        #elseif os(macOS)
        .listStyle(.inset)
        #endif
    }

    private func partitionRow(_ partition: StoragePartitionSummary) -> some View {
        let info = partitionDisplayInfo(id: partition.id, t: t)
        return VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
            HStack(spacing: SemanticColors.spacingSm) {
                Image(systemName: info.icon)
                    .foregroundStyle(partition.encrypted ? SemanticColors.success : SemanticColors.info)
                    .accessibilityHidden(true)
                Text(info.title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text(dpFormatBytes(partition.totalBytes))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }

            Text(info.desc)
                .font(.caption)
                .foregroundStyle(.secondary)

            if !partition.path.isEmpty {
                Text(partition.path)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            HStack(spacing: SemanticColors.spacingXs) {
                StatusBadge(
                    text: "\(partition.fileCount) \(t("storageFilesUnit", "files"))",
                    color: SemanticColors.neutral
                )
                if partition.encrypted {
                    StatusBadge(text: t("storageBadgeEncrypted", "Encrypted"), color: SemanticColors.success)
                }
                if partition.clearable {
                    StatusBadge(text: t("storageBadgeClearable", "Clearable"), color: SemanticColors.warning)
                }
                if partition.exportable {
                    StatusBadge(text: t("storageBadgeExportable", "Exportable"), color: SemanticColors.info)
                }
                if partition.includedInDiagnosticBundle {
                    StatusBadge(text: t("storageBadgeDiagIncluded", "In Diagnostics"), color: SemanticColors.info)
                }
            }

            if !partition.sortedDetails.isEmpty {
                ForEach(partition.sortedDetails.prefix(6)) { entry in
                    InfoLine(label: entry.key, value: entry.value)
                }
            }
        }
        .padding(.vertical, SemanticColors.spacingXs / 2)
        .accessibilityElement(children: .combine)
    }
}

/// 一键脱敏故障诊断与导出中心：展示最新错误编号、错误环、面包屑、导出前脱敏全文预览与隐私承诺。
public struct SanitizedDiagnosticsView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: SanitizedDiagnosticsStore
    @State private var selectedFormat: DiagnosticBundleFormat = .humanReadable
    @State private var confirmClear = false
    @State private var notice: String?

    public init(channel: any DataChannel) {
        _store = StateObject(wrappedValue: SanitizedDiagnosticsStore(channel: channel))
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        Group {
            if store.isLoading && store.summary.errors.isEmpty && store.summary.breadcrumbs.isEmpty && store.preview.text.isEmpty {
                LoadingView()
            } else {
                listContent
            }
        }
        .navigationTitle(t("sanitizedDiagTitle", "Diagnostic Export"))
        #if os(iOS)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await store.load(format: selectedFormat) }
                } label: {
                    Label(t("commonRefresh", "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading || store.isPreviewLoading)
                .accessibilityLabel(t("commonRefresh", "Refresh"))
            }
        }
        #endif
        .confirmationDialog(
            t("storageClearLogsConfirm", "Clear diagnostic logs and error ring?"),
            isPresented: $confirmClear,
            titleVisibility: .visible
        ) {
            Button(t("commonClear", "Clear"), role: .destructive) {
                Task {
                    if await store.clearDiagnosticLogs(clearMemoryRing: true) {
                        $notice.showOperationNotice(t("storageLogsCleared", "Diagnostic logs cleared"))
                    }
                }
            }
            Button(t("commonCancel", "Cancel"), role: .cancel) {}
        }
        .operationNotice(notice)
        .task { await store.load(format: selectedFormat) }
    }

    private var listContent: some View {
        List {
            Section {
                HStack(spacing: SemanticColors.spacingSm) {
                    VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                        Text(t("sanitizedDiagLatestErrorId", "Latest Error ID"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(store.summary.latestErrorId.isEmpty ? "--" : store.summary.latestErrorId)
                            .font(.subheadline.monospaced().weight(.semibold))
                            .textSelection(.enabled)
                    }
                    Spacer()
                    if !store.summary.latestErrorId.isEmpty {
                        Button {
                            copyTextToClipboard(store.summary.latestErrorId)
                            $notice.showOperationNotice(t("commonCopied", "Copied"))
                        } label: {
                            Label(t("commonCopy", "Copy"), systemImage: "doc.on.doc")
                        }
                        .accessibilityLabel(t("sanitizedDiagCopyErrorId", "Copy Latest Error ID"))
                    }
                }
                InfoLine(
                    label: t("sanitizedDiagErrorRing", "Error Ring"),
                    value: store.summary.maxErrors > 0
                        ? "\(store.summary.errorCount) / \(store.summary.maxErrors)"
                        : "\(store.summary.errorCount)"
                )
                InfoLine(
                    label: t("sanitizedDiagBreadcrumbs", "Operation Breadcrumbs"),
                    value: store.summary.maxBreadcrumbs > 0
                        ? "\(store.summary.breadcrumbCount) / \(store.summary.maxBreadcrumbs)"
                        : "\(store.summary.breadcrumbCount)"
                )
                InfoLine(
                    label: t("settingsLogLevel", "Log Level"),
                    value: store.summary.logLevel.uppercased()
                )
            } header: {
                HStack {
                    Text(t("sanitizedDiagSummaryTitle", "Diagnostics Summary"))
                    #if os(macOS)
                    Spacer()
                    Button {
                        Task { await store.load(format: selectedFormat) }
                    } label: {
                        Label(t("commonRefresh", "Refresh"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.borderless)
                    .disabled(store.isLoading || store.isPreviewLoading)
                    .accessibilityLabel(t("commonRefresh", "Refresh"))
                    #endif
                }
            }

            Section {
                Picker(t("sanitizedDiagFormatLabel", "Export Format"), selection: $selectedFormat) {
                    Text(t("sanitizedDiagFormatHuman", "Human Readable")).tag(DiagnosticBundleFormat.humanReadable)
                    Text(t("sanitizedDiagFormatAgent", "Structured (AI Agent)")).tag(DiagnosticBundleFormat.aiAgent)
                }
                .onChange(of: selectedFormat) { _ in
                    Task { await store.refreshPreview(format: selectedFormat) }
                }

                HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(SemanticColors.success)
                        .accessibilityHidden(true)
                    Text(AppleBilingualStrings.localizePrivacyNotice(store.preview.privacyNotice, using: translations))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, SemanticColors.spacingXs / 2)

                Button {
                    Task {
                        guard let result = await store.exportBundle(format: selectedFormat) else { return }
                        if result.success {
                            let label = result.displayName.isEmpty ? t("sanitizedDiagExportSuccess", "Diagnostic bundle exported") : result.displayName
                            $notice.showOperationNotice(label)
                        }
                    }
                } label: {
                    if store.isExporting {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(t("sanitizedDiagExportAction", "Export Sanitized Bundle"), systemImage: "square.and.arrow.up")
                    }
                }
                .disabled(store.isExporting)
                .accessibilityLabel(t("sanitizedDiagExportAction", "Export Sanitized Bundle"))

                Button(role: .destructive) {
                    confirmClear = true
                } label: {
                    Label(t("storageClearLogsAction", "Clear Diagnostic Logs"), systemImage: "trash")
                }
                .accessibilityLabel(t("storageClearLogsAction", "Clear Diagnostic Logs"))

                if let exported = store.lastExport, exported.success {
                    InfoLine(
                        label: t("sanitizedDiagLastExport", "Last Export"),
                        value: exported.displayName.isEmpty ? exported.filePath : exported.displayName
                    )
                }
            } header: {
                Text(t("sanitizedDiagActionsTitle", "Export & Privacy"))
            }

            if !store.summary.errors.isEmpty {
                Section {
                    ForEach(store.summary.errors) { entry in
                        VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                            HStack(spacing: SemanticColors.spacingXs) {
                                if !entry.errorId.isEmpty {
                                    StatusBadge(text: entry.errorId, color: SemanticColors.danger)
                                }
                                if !entry.source.isEmpty {
                                    Text(entry.source)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if !entry.timestamp.isEmpty {
                                    Text(entry.timestamp)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Text(entry.message)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                        .padding(.vertical, SemanticColors.spacingXs / 2)
                    }
                } header: {
                    Text(t("sanitizedDiagRecentErrors", "Sanitized Error Ring"))
                }
            }

            if !store.summary.breadcrumbs.isEmpty {
                Section {
                    ForEach(store.summary.breadcrumbs) { crumb in
                        VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                            HStack(spacing: SemanticColors.spacingXs) {
                                if !crumb.category.isEmpty {
                                    StatusBadge(text: crumb.category, color: SemanticColors.info)
                                }
                                Text(crumb.action)
                                    .font(.caption.weight(.medium))
                                Spacer()
                                if !crumb.timestamp.isEmpty {
                                    Text(crumb.timestamp)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            if !crumb.detail.isEmpty {
                                Text(crumb.detail)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, SemanticColors.spacingXs / 2)
                    }
                } header: {
                    Text(t("sanitizedDiagBreadcrumbs", "Operation Breadcrumbs"))
                }
            }

            Section {
                if store.isPreviewLoading && store.preview.text.isEmpty {
                    ProgressView().controlSize(.small)
                } else if store.preview.text.isEmpty {
                    Text(t("sanitizedDiagPreviewEmpty", "No sanitized log entries available yet."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(store.preview.text)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
            } header: {
                HStack {
                    Text(t("sanitizedDiagPreviewTitle", "Sanitized Bundle Preview"))
                    Spacer()
                    if !store.preview.text.isEmpty {
                        Button {
                            copyTextToClipboard(store.preview.text)
                            $notice.showOperationNotice(t("commonCopied", "Copied"))
                        } label: {
                            Image(systemName: "doc.on.doc")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(t("sanitizedDiagCopyPreview", "Copy Preview"))
                    }
                }
            }

            if let errorMessage = store.errorMessage {
                Section {
                    Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                        .font(.caption)
                        .foregroundStyle(SemanticColors.danger)
                }
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .refreshable { await store.load(format: selectedFormat) }
        #elseif os(macOS)
        .listStyle(.inset)
        #endif
    }
}
