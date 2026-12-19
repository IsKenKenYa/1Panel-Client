import AppleSharedUI
import SwiftUI

/// 工具箱入口：设备快照与 DNS 校验。
struct ToolboxView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = ToolboxStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var dns = ""
    @State private var toastText: String?

    var body: some View {
        Group {
            if store.isLoading && store.entries.isEmpty {
                LoadingView()
            } else {
                List {
                    Section(translations.get("toolboxDeviceOverviewTitle", fallback: "Device Overview")) {
                        ForEach(store.entries) { item in
                            InfoLine(label: item.key, value: item.value)
                        }
                    }
                    Section(translations.get("toolboxDeviceDnsCheckTitle", fallback: "DNS Check")) {
                        TextField(translations.get("toolboxDeviceDnsLabel", fallback: "DNS server"), text: $dns)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button {
                            Task {
                                let ok = await store.verifyDns(
                                    dns,
                                    failureFallback: translations.get(
                                        "toolboxDeviceDnsUnreachable",
                                        fallback: "DNS is unreachable"
                                    )
                                )
                                if ok {
                                    $toastText.showOperationNotice(
                                        translations.get("toolboxDeviceDnsReachable", fallback: "DNS reachable")
                                    )
                                }
                            }
                        } label: {
                            if store.isVerifying {
                                ProgressView().controlSize(.small)
                            } else {
                                Label(
                                    translations.get("toolboxDeviceDnsCheckAction", fallback: "Verify DNS"),
                                    systemImage: "checkmark.shield"
                                )
                            }
                        }
                        .disabled(store.isVerifying || dns.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    if let errorMessage = store.errorMessage {
                        Section {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(DesignTokens.semanticDanger)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await store.load()
                }
            }
        }
        .navigationTitle(translations.get("toolboxCenterTitle", fallback: "Toolbox"))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task { await store.load() }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .operationNotice(toastText)
        .task {
            await store.load()
        }
    }
}

/// SSH 服务入口：状态、操作与原始配置。
struct SSHModuleView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = SSHServiceStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var pendingOperation: String?
    @State private var toastText: String?

    var body: some View {
        Form {
            Section(translations.get("sshSettingsServiceSectionTitle", fallback: "Service")) {
                if store.isLoading {
                    ProgressView().controlSize(.small)
                } else if store.info.isExist {
                    InfoLine(
                        label: translations.get("commonStatus", fallback: "Status"),
                        value: store.info.isActive
                            ? translations.get("systemSettingsEnabled", fallback: "Enabled")
                            : translations.get("systemSettingsDisabled", fallback: "Disabled")
                    )
                    InfoLine(
                        label: translations.get("sshPortLabel", fallback: "Port"),
                        value: store.info.port.isEmpty ? "--" : store.info.port
                    )
                    if !store.info.listenAddress.isEmpty {
                        InfoLine(
                            label: translations.get("sshListenAddressLabel", fallback: "Listen Address"),
                            value: store.info.listenAddress
                        )
                    }
                    HStack(spacing: DesignTokens.spacingMd) {
                        Button(translations.get("sshStartAction", fallback: "Start")) { pendingOperation = "start" }
                        Button(translations.get("sshStopAction", fallback: "Stop"), role: .destructive) { pendingOperation = "stop" }
                        Button(translations.get("sshRestartAction", fallback: "Restart")) { pendingOperation = "restart" }
                    }
                } else {
                    Text(translations.get("sshNotInstalled", fallback: "SSH service is not installed"))
                        .foregroundStyle(.secondary)
                }
            }

            Section(translations.get("sshSettingsRawFileSectionTitle", fallback: "Raw File")) {
                TextEditor(text: $store.config)
                    .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                    .frame(minHeight: 220)
                HStack {
                    Spacer()
                    Button {
                        Task {
                            let ok = await store.saveConfig(
                                failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
                            )
                            if ok {
                                $toastText.showOperationNotice(
                                    translations.get("commonSaveSuccess", fallback: "Saved")
                                )
                            }
                        }
                    } label: {
                        if store.isSaving {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(translations.get("commonSave", fallback: "Save"))
                        }
                    }
                    .disabled(store.isSaving || !store.hasUnsavedChanges)
                }
            }

            if let errorMessage = store.errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(DesignTokens.semanticDanger)
                }
            }
        }
        .navigationTitle(translations.get("serverModuleSsh", fallback: "SSH Service"))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task { await store.load() }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .confirmationDialog(
            operationLabel(pendingOperation ?? ""),
            isPresented: Binding(get: { pendingOperation != nil }, set: { if !$0 { pendingOperation = nil } }),
            titleVisibility: .visible
        ) {
            if let operation = pendingOperation {
                Button(operationLabel(operation), role: operation == "stop" ? .destructive : nil) {
                    pendingOperation = nil
                    Task {
                        let ok = await store.operate(
                            operation,
                            failureFallback: translations.get("commonOperationFailed", fallback: "Operation failed")
                        )
                        if ok {
                            $toastText.showOperationNotice(
                                translations.get("commonOperationSuccess", fallback: "Operation succeeded")
                            )
                        }
                    }
                }
                Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {
                    pendingOperation = nil
                }
            }
        } message: {
            Text(translations.get("sshOperationConfirm", fallback: "Apply this SSH service operation?"))
        }
        .operationNotice(toastText)
        .task {
            await store.load()
        }
    }

    private func operationLabel(_ operation: String) -> String {
        switch operation {
        case "start": return translations.get("sshStartAction", fallback: "Start")
        case "stop": return translations.get("sshStopAction", fallback: "Stop")
        case "restart": return translations.get("sshRestartAction", fallback: "Restart")
        default: return operation
        }
    }
}

/// OpenResty 网关入口：状态、模块、HTTPS 与配置内容。
struct OpenrestyView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = OpenrestyStore(channel: IOSDataChannel(channelManager: .shared))

    var body: some View {
        Group {
            if store.isLoading && store.snapshot.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.snapshot.isEmpty {
                ErrorView(message: errorMessage) {
                    Task { await store.load() }
                }
            } else {
                List {
                    Section(translations.get("openrestyPageTitle", fallback: "OpenResty")) {
                        InfoLine(
                            label: translations.get("commonStatus", fallback: "Status"),
                            value: store.snapshot.status.isEmpty ? "--" : store.snapshot.status
                        )
                    }
                    if !store.snapshot.modulesText.isEmpty {
                        Section(translations.get("openrestyModulesTitle", fallback: "Modules")) {
                            Text(store.snapshot.modulesText)
                                .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                    if !store.snapshot.httpsText.isEmpty {
                        Section(translations.get("websitesHttpsTitle", fallback: "HTTPS")) {
                            Text(store.snapshot.httpsText)
                                .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                    if !store.snapshot.configContent.isEmpty {
                        Section(translations.get("openrestyConfigTitle", fallback: "Configuration")) {
                            Text(store.snapshot.configContent)
                                .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await store.load()
                }
            }
        }
        .navigationTitle(translations.get("openrestyPageTitle", fallback: "OpenResty"))
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .task {
            await store.load()
        }
    }
}
