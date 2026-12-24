import AppleSharedUI
import SwiftUI

/// macOS 法律中心：隐私政策、服务条款与开源依赖许可浏览。
struct LegalCenterView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = LegalDocumentsStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var selectedPackage: String?
    @State private var showMainlandSdkDisclosure = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(translations.get("settingsLegalCenterTitle", fallback: "Legal"))
                    .font(.headline)
                Spacer()
                Button(translations.get("commonClose", fallback: "Close")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(DesignTokens.spacingLg)

            Divider()

            Form {
                Section(translations.get("settingsLegalDocumentsTitle", fallback: "Legal Documents")) {
                    ForEach(store.documents) { doc in
                        Button {
                            Task { await store.openDocument(id: doc.id) }
                        } label: {
                            HStack {
                                Text(translations.get(doc.titleKey, fallback: doc.id))
                                Spacer()
                                Image(systemName: "arrow.up.right.square")
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        showMainlandSdkDisclosure = true
                    } label: {
                        HStack {
                            Text(
                                translations.get(
                                    "settingsMainlandSdkDisclosureTitle",
                                    fallback: "Mainland China SDK Disclosure"
                                )
                            )
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                if !store.licensePackages.isEmpty {
                    Section(translations.get("settingsLegalOpenSourceLicense", fallback: "Open Source Licenses")) {
                        ForEach(store.licensePackages.prefix(80), id: \.self) { pkg in
                            Button {
                                selectedPackage = pkg
                                Task { await store.loadPackageLicenses(pkg) }
                            } label: {
                                HStack {
                                    Text(pkg)
                                    Spacer()
                                    if selectedPackage == pkg {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(DesignTokens.semanticInfo)
                                            .accessibilityHidden(true)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let selectedPackage, !store.selectedPackageLicenses.isEmpty {
                    Section(selectedPackage) {
                        Text(store.selectedPackageLicenses.joined(separator: "\n\n"))
                            .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 620, height: 540)
        .sheet(isPresented: $showMainlandSdkDisclosure) {
            NavigationStack {
                AppleSharedUI.MainlandSdkDisclosureView(
                    channel: MacOSDataChannel(channelManager: .shared)
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(translations.get("commonClose", fallback: "Close")) {
                            showMainlandSdkDisclosure = false
                        }
                        .keyboardShortcut(.cancelAction)
                    }
                }
            }
            .environment(\.translationsProvider, translations)
            .frame(minWidth: 560, minHeight: 480)
        }
        .task {
            await store.loadDocuments()
            await store.loadLicensePackages()
        }
    }
}

/// macOS 存储与缓存设置。
struct StorageSettingsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = StorageSettingsStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var folderText = ""
    @State private var confirmClear = false
    @State private var notice: String?
    @Environment(\.dismiss) private var dismiss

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
        VStack(spacing: 0) {
            HStack {
                Text(translations.get("settingsStorage", fallback: "Storage")).font(.headline)
                Spacer()
                Button(translations.get("commonClose", fallback: "Close")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(DesignTokens.spacingLg)

            Divider()

            Form {
                Section(translations.get("settingsCacheTitle", fallback: "Cache Policy")) {
                    Picker(
                        translations.get("settingsCacheStrategy", fallback: "Strategy"),
                        selection: Binding(
                            get: { store.state.strategy },
                            set: { value in Task { _ = await store.update(key: "strategy", value: value) } }
                        )
                    ) {
                        ForEach(strategies, id: \.self) { Text(strategyLabel($0)).tag($0) }
                    }
                    Picker(
                        translations.get("settingsCacheMaxSize", fallback: "Max Size"),
                        selection: Binding(
                            get: { store.state.maxSizeMB },
                            set: { value in Task { _ = await store.update(key: "maxSizeMB", value: value) } }
                        )
                    ) {
                        ForEach(sizes, id: \.self) { Text("\($0) MB").tag($0) }
                    }
                    Button(role: .destructive) { confirmClear = true } label: {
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
                        Button(translations.get("commonSave", fallback: "Save")) {
                            Task {
                                if await store.update(key: "folder", value: folderText, failureMessage: translations.get("commonSaveFailed", fallback: "Invalid folder name")) {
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
                    Section { Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger) }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 560, height: 480)
        .confirmationDialog(
            translations.get("settingsCacheClearConfirm", fallback: "Clear Cache?"),
            isPresented: $confirmClear,
            titleVisibility: .visible
        ) {
            Button(translations.get("settingsCacheClear", fallback: "Clear"), role: .destructive) {
                Task {
                    if await store.update(key: "clear") {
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

/// macOS 反馈与日志中心。
struct FeedbackCenterView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = FeedbackSettingsStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var confirmClear = false
    @State private var notice: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(translations.get("settingsFeedbackCenterTitle", fallback: "Feedback Center")).font(.headline)
                Spacer()
                Button(translations.get("commonClose", fallback: "Close")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(DesignTokens.spacingLg)

            Divider()

            Form {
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
                        ForEach(store.state.levels, id: \.self) { Text($0.uppercased()).tag($0) }
                    }
                    .disabled(store.state.levelLocked)
                }
                Section(translations.get("settingsFeedbackActionsTitle", fallback: "Diagnostics Actions")) {
                    HStack(spacing: DesignTokens.spacingMd) {
                        Button {
                            Task {
                                if await store.copyTemplate("KenPanel Issue Report") {
                                    $notice.showOperationNotice(translations.get("commonCopied", fallback: "Copied"))
                                }
                            }
                        } label: {
                            Label(translations.get("settingsCopyFeedbackTemplate", fallback: "Copy Template"), systemImage: "doc.on.doc")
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
                        Button(role: .destructive) { confirmClear = true } label: {
                            Label(translations.get("settingsClearLogs", fallback: "Clear Logs"), systemImage: "trash")
                        }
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
                    Section { Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger) }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 620, height: 520)
        .confirmationDialog(
            translations.get("settingsClearLogsConfirm", fallback: "Clear all local logs?"),
            isPresented: $confirmClear,
            titleVisibility: .visible
        ) {
            Button(translations.get("commonClear", fallback: "Clear"), role: .destructive) {
                Task {
                    if await store.clearLogs() {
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
