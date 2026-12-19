import AppleSharedUI
import SwiftUI

/// macOS 安全网关中心：TLS 状态、风险提示与配置回滚。
struct SecurityGatewayView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = SecurityGatewayStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var confirmRollback = false
    @State private var notice: String?

    var body: some View {
        Group {
            if store.isLoading && store.state.certificates.isEmpty && store.state.risks.isEmpty {
                LoadingView()
            } else {
                List {
                    Section(translations.get("securityGatewayOverviewTitle", fallback: "Gateway Status")) {
                        InfoLine(
                            label: translations.get("panelSslTitle", fallback: "Panel TLS"),
                            value: store.state.panelTlsEnabled
                                ? translations.get("systemSettingsEnabled", fallback: "Enabled")
                                : translations.get("systemSettingsDisabled", fallback: "Disabled")
                        )
                        InfoLine(
                            label: translations.get("openrestyPageTitle", fallback: "OpenResty"),
                            value: store.state.openRestyRunning
                                ? translations.get("statusRunning", fallback: "Running")
                                : translations.get("statusStopped", fallback: "Stopped")
                        )
                        InfoLine(
                            label: translations.get("securityGatewayExpiringCerts", fallback: "Expiring Certificates"),
                            value: "\(store.state.expiringCertificateCount)"
                        )
                    }
                    if !store.state.risks.isEmpty {
                        Section(translations.get("securityGatewayRisksTitle", fallback: "Risks")) {
                            ForEach(store.state.risks) { risk in
                                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                    HStack {
                                        Text(risk.title).font(.subheadline.weight(.medium))
                                        Spacer()
                                        StatusBadge(text: risk.level, color: StatusPalette.serviceStatus(risk.level))
                                    }
                                    Text(risk.message).font(.caption).foregroundStyle(.secondary)
                                }
                                .padding(.vertical, DesignTokens.spacingXs / 2)
                            }
                        }
                    }
                    if !store.state.recentSnapshots.isEmpty {
                        Section(translations.get("securityGatewaySnapshotsTitle", fallback: "Recent Snapshots")) {
                            ForEach(store.state.recentSnapshots) { snapshot in
                                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                    Text(snapshot.title).font(.subheadline.weight(.medium))
                                    if !snapshot.summary.isEmpty {
                                        Text(snapshot.summary).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Text(snapshot.createdAt).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            Button(role: .destructive) { confirmRollback = true } label: {
                                if store.isRollingBack {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Label(translations.get("securityGatewayRollbackAction", fallback: "Rollback Latest Snapshot"), systemImage: "arrow.uturn.backward")
                                }
                            }
                            .disabled(store.isRollingBack)
                        }
                    }
                    if let errorMessage = store.errorMessage {
                        Section {
                            Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("securityGatewayTitle", fallback: "Security Gateway"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .confirmationDialog(
            translations.get("securityGatewayRollbackConfirm", fallback: "Rollback latest gateway configuration?"),
            isPresented: $confirmRollback,
            titleVisibility: .visible
        ) {
            Button(translations.get("securityGatewayRollbackAction", fallback: "Rollback"), role: .destructive) {
                Task {
                    let ok = await store.rollbackLatest()
                    $notice.showOperationNotice(
                        ok
                            ? translations.get("commonOperationSuccess", fallback: "Rolled back")
                            : translations.get("commonOperationFailed", fallback: "Rollback failed")
                    )
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {}
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}

/// macOS MFA 与面板安全入口。
struct MfaVerificationView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = PanelMfaStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var notice: String?

    var body: some View {
        Form {
            Section {
                Text(translations.get("securityMfaDescription", fallback: "Manage MFA (two-factor authentication) and account verification inside your 1Panel web console."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if store.isLoading && store.entrance == nil {
                Section { ProgressView().controlSize(.small) }
            } else if let entrance = store.entrance {
                Section(translations.get("securityMfaEntranceSectionTitle", fallback: "Panel Entrance")) {
                    InfoLine(label: translations.get("serverUrlLabel", fallback: "Server URL"), value: entrance.serverUrl)
                    InfoLine(label: translations.get("settingsSecurityEntrance", fallback: "Security Entrance"), value: entrance.securityEntrance.isEmpty ? "--" : entrance.securityEntrance)
                    Button {
                        Task {
                            if await store.openInBrowser() {
                                $notice.showOperationNotice(translations.get("commonOpenedInBrowser", fallback: "Opened in browser"))
                            }
                        }
                    } label: {
                        Label(translations.get("securityMfaOpenAction", fallback: "Open Panel Security Settings"), systemImage: "safari")
                    }
                }
            }
            if let errorMessage = store.errorMessage {
                Section {
                    Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger)
                    Button(translations.get("commonRetry", fallback: "Retry")) { Task { await store.load() } }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(translations.get("securityMfaTitle", fallback: "MFA & Verification"))
        .operationNotice(notice)
        .task { await store.load() }
    }
}

/// macOS 应用锁细化设置。
struct AppLockSettingsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = AppLockSettingsStore(channel: MacOSDataChannel(channelManager: .shared))
    private let relockOptions = [0, 1, 5, 15, 30]

    var body: some View {
        Form {
            Section(translations.get("appLockTitle", fallback: "App Lock")) {
                Toggle(
                    translations.get("appLockEnable", fallback: "Enable App Lock"),
                    isOn: Binding(
                        get: { store.state.enabled },
                        set: { value in
                            Task {
                                _ = await store.update(
                                    key: "enabled",
                                    value: value,
                                    reason: translations.get("appLockUnlockReasonEnable", fallback: "Verify your identity to update App Lock"),
                                    failureMessage: translations.get("appLockAuthFailed", fallback: "Authentication failed")
                                )
                            }
                        }
                    )
                )
                .disabled(!store.state.supported)
                if let reason = store.state.reason, !store.state.supported {
                    Text(reason).font(.caption).foregroundStyle(.secondary)
                }
            }
            if store.state.enabled {
                Section(translations.get("appLockBehaviorTitle", fallback: "Lock Policy")) {
                    Toggle(
                        translations.get("appLockLockOnOpen", fallback: "Lock on app open"),
                        isOn: Binding(
                            get: { store.state.lockOnAppOpen },
                            set: { value in Task { _ = await store.update(key: "lockOnAppOpen", value: value) } }
                        )
                    )
                    Toggle(
                        translations.get("appLockLockOnProtectedModule", fallback: "Lock protected modules"),
                        isOn: Binding(
                            get: { store.state.lockOnProtectedModule },
                            set: { value in Task { _ = await store.update(key: "lockOnProtectedModule", value: value) } }
                        )
                    )
                    Picker(
                        translations.get("appLockRelockTimeout", fallback: "Auto-lock delay"),
                        selection: Binding(
                            get: { store.state.relockAfterMinutes },
                            set: { value in Task { _ = await store.update(key: "relockAfterMinutes", value: value) } }
                        )
                    ) {
                        ForEach(relockOptions, id: \.self) { minutes in
                            Text(minutes == 0 ? translations.get("appLockImmediately", fallback: "Immediately") : "\(minutes) min").tag(minutes)
                        }
                    }
                }
                if !store.state.modules.isEmpty {
                    Section(translations.get("appLockProtectedModulesTitle", fallback: "Protected Modules")) {
                        ForEach(store.state.modules) { module in
                            Toggle(
                                translations.get(module.titleKey, fallback: module.id),
                                isOn: Binding(
                                    get: { store.state.protectedModuleIds.contains(module.id) },
                                    set: { isOn in
                                        var next = store.state.protectedModuleIds
                                        if isOn { next.insert(module.id) } else { next.remove(module.id) }
                                        Task { _ = await store.update(key: "protectedModuleIds", value: Array(next).sorted()) }
                                    }
                                )
                            )
                        }
                    }
                }
            }
            if let errorMessage = store.errorMessage {
                Section { Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger) }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(translations.get("appLockTitle", fallback: "App Lock"))
        .task { await store.load() }
    }
}
