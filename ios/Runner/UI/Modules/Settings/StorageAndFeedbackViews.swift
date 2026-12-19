import AppleSharedUI
import SwiftUI

/// 存储与缓存设置：缓存策略、上限、文件保存目录与清理。
struct StorageSettingsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = StorageSettingsStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var folderText = ""
    @State private var confirmClear = false
    @State private var notice: String?

    private let strategies = ["memoryOnly", "diskOnly", "hybrid"]
    private let sizes = [50, 100, 250, 500]

    private func strategyLabel(_ strategy: String) -> String {
        switch strategy {
        case "memoryOnly": return translations.get("settingsCacheStrategyMemory", fallback: "Memory Only")
        case "diskOnly": return translations.get("settingsCacheStrategyDisk", fallback: "Disk Only")
        case "hybrid": return translations.get("settingsCacheStrategyHybrid", fallback: "Hybrid")
        default: return strategy
        }
    }

    var body: some View {
        Form {
            Section(translations.get("storageTransparencyTitle", fallback: "Storage & Cache Transparency")) {
                NavigationLink(value: SettingsPageRoute.storageTransparency) {
                    Label(translations.get("storageTransparencyOpen", fallback: "Inspect Partitions & Hit Rate"), systemImage: "chart.pie")
                }
            }

            Section(translations.get("settingsCacheTitle", fallback: "Cache Policy")) {
                Picker(
                    translations.get("settingsCacheStrategy", fallback: "Strategy"),
                    selection: Binding(
                        get: { store.state.strategy },
                        set: { value in Task { _ = await store.update(key: "strategy", value: value) } }
                    )
                ) {
                    ForEach(strategies, id: \.self) { strategy in
                        Text(strategyLabel(strategy)).tag(strategy)
                    }
                }

                Picker(
                    translations.get("settingsCacheMaxSize", fallback: "Max Size"),
                    selection: Binding(
                        get: { store.state.maxSizeMB },
                        set: { value in Task { _ = await store.update(key: "maxSizeMB", value: value) } }
                    )
                ) {
                    ForEach(sizes, id: \.self) { mb in
                        Text("\(mb) MB").tag(mb)
                    }
                }

                Button(role: .destructive) {
                    confirmClear = true
                } label: {
                    Label(translations.get("settingsCacheClear", fallback: "Clear Cache"), systemImage: "trash")
                }
            }

            Section(translations.get("settingsFileStorageTitle", fallback: "Downloads")) {
                Toggle(
                    translations.get("settingsUseFilePicker", fallback: "Always use file picker"),
                    isOn: Binding(
                        get: { store.state.usePicker },
                        set: { value in Task { _ = await store.update(key: "usePicker", value: value) } }
                    )
                )
                HStack(spacing: DesignTokens.spacingSm) {
                    TextField(translations.get("settingsExportFolder", fallback: "Subfolder name"), text: $folderText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button(translations.get("commonSave", fallback: "Save")) {
                        Task {
                            let ok = await store.update(
                                key: "folder",
                                value: folderText,
                                failureMessage: translations.get("commonSaveFailed", fallback: "Invalid folder name")
                            )
                            if ok {
                                $notice.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
                            }
                        }
                    }
                }
            }

            if !store.state.statsEntries.isEmpty {
                Section(translations.get("settingsCacheStatsTitle", fallback: "Memory Cache")) {
                    ForEach(store.state.statsEntries) { entry in
                        InfoLine(label: entry.key, value: entry.value)
                    }
                }
            }

            if let errorMessage = store.errorMessage {
                Section {
                    Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger)
                }
            }
        }
        .navigationTitle(translations.get("settingsStorage", fallback: "Storage"))
        .confirmationDialog(
            translations.get("settingsCacheClearConfirm", fallback: "Clear Cache?"),
            isPresented: $confirmClear,
            titleVisibility: .visible
        ) {
            Button(translations.get("settingsCacheClear", fallback: "Clear"), role: .destructive) {
                Task {
                    let ok = await store.update(key: "clear")
                    if ok {
                        $notice.showOperationNotice(translations.get("settingsCacheCleared", fallback: "Cache cleared"))
                    }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {}
        }
        .operationNotice(notice)
        .task {
            await store.load()
            folderText = store.state.folder
        }
    }
}

/// 反馈与日志中心：日志等级、预览、模板复制、导出与清理。
struct FeedbackCenterView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = FeedbackSettingsStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var confirmClear = false
    @State private var notice: String?

    var body: some View {
        Form {
            Section(translations.get("sanitizedDiagTitle", fallback: "Diagnostic Export")) {
                NavigationLink(value: SettingsPageRoute.sanitizedDiagnostics) {
                    Label(translations.get("sanitizedDiagOpen", fallback: "Preview & Export Sanitized Bundle"), systemImage: "checkmark.shield")
                }
            }

            Section(translations.get("settingsFeedbackLogSectionTitle", fallback: "Logging")) {
                InfoLine(
                    label: translations.get("settingsReleaseChannel", fallback: "Channel"),
                    value: translations.get(store.state.channelTitleKey, fallback: store.state.channelTitleKey)
                )
                Picker(
                    translations.get("settingsLogLevel", fallback: "Log Level"),
                    selection: Binding(
                        get: { store.state.logLevel },
                        set: { value in Task { _ = await store.updateLogLevel(value) } }
                    )
                ) {
                    ForEach(store.state.levels, id: \.self) { level in
                        Text(level.uppercased()).tag(level)
                    }
                }
                .disabled(store.state.levelLocked)
            }

            Section(translations.get("settingsFeedbackActionsTitle", fallback: "Diagnostics Actions")) {
                Button {
                    Task {
                        let ok = await store.copyTemplate("KenPanel Issue Report")
                        if ok {
                            $notice.showOperationNotice(translations.get("commonCopied", fallback: "Copied"))
                        }
                    }
                } label: {
                    Label(translations.get("settingsCopyFeedbackTemplate", fallback: "Copy Feedback Template"), systemImage: "doc.on.doc")
                }

                Button {
                    Task {
                        if let fileName = await store.exportLogs() {
                            $notice.showOperationNotice(fileName)
                        }
                    }
                } label: {
                    Label(translations.get("settingsExportLogs", fallback: "Export Logs"), systemImage: "square.and.arrow.up")
                }

                Button(role: .destructive) {
                    confirmClear = true
                } label: {
                    Label(translations.get("settingsClearLogs", fallback: "Clear Logs"), systemImage: "trash")
                }
            }

            if !store.logPreview.isEmpty {
                Section(translations.get("settingsLogPreviewTitle", fallback: "Recent Logs")) {
                    Text(store.logPreview)
                        .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                        .textSelection(.enabled)
                }
            }

            if let errorMessage = store.errorMessage {
                Section {
                    Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger)
                }
            }
        }
        .navigationTitle(translations.get("settingsFeedbackCenterTitle", fallback: "Feedback Center"))
        .confirmationDialog(
            translations.get("settingsClearLogsConfirm", fallback: "Clear all local logs?"),
            isPresented: $confirmClear,
            titleVisibility: .visible
        ) {
            Button(translations.get("commonClear", fallback: "Clear"), role: .destructive) {
                Task {
                    let ok = await store.clearLogs()
                    if ok {
                        $notice.showOperationNotice(translations.get("commonOperationSuccess", fallback: "Logs cleared"))
                    }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {}
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}
