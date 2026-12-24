import AppleSharedUI
import SwiftUI

/// 安全网关中心：直接复用共享 `AppleSharedUI.SecurityGatewayView`。
struct SecurityGatewayView: View {
    var body: some View {
        AppleSharedUI.SecurityGatewayView(channel: IOSDataChannel(channelManager: .shared))
    }
}

/// MFA 与面板安全入口：读取安全入口地址并在浏览器中打开账号安全与 MFA 设置。
struct MfaVerificationView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = PanelMfaStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var notice: String?

    var body: some View {
        Form {
            Section {
                Text(translations.get("securityMfaDescription", fallback: "Manage MFA (two-factor authentication) and account verification inside your 1Panel web console."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section(translations.get("panelSessionSectionTitle", fallback: "Panel Account Session")) {
                NavigationLink {
                    AppleSharedUI.PasskeySecurityView(
                        channel: IOSDataChannel(channelManager: .shared)
                    )
                    .environment(\.translationsProvider, translations)
                } label: {
                    Label(
                        translations.get("securitySettingsPasskeySection", fallback: "Passkey"),
                        systemImage: "person.badge.key"
                    )
                }
            }

            if store.isLoading && store.entrance == nil {
                Section { LoadingView() }
            } else if let entrance = store.entrance {
                Section(translations.get("securityMfaEntranceSectionTitle", fallback: "Panel Entrance")) {
                    InfoLine(label: translations.get("serverUrlLabel", fallback: "Server URL"), value: entrance.serverUrl)
                    InfoLine(
                        label: translations.get("settingsSecurityEntrance", fallback: "Security Entrance"),
                        value: entrance.securityEntrance.isEmpty ? "--" : entrance.securityEntrance
                    )
                    Button {
                        Task {
                            let ok = await store.openInBrowser()
                            if ok {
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
                    Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                        .font(.caption)
                        .foregroundStyle(DesignTokens.semanticDanger)
                    Button(translations.get("commonRetry", fallback: "Retry")) {
                        Task { await store.load() }
                    }
                }
            }
        }
        .navigationTitle(translations.get("securityMfaTitle", fallback: "MFA & Verification"))
        .operationNotice(notice)
        .task { await store.load() }
    }
}

/// 应用锁细化设置：启动锁定、受保护模块锁定、自动重新锁定时长与受保护模块清单。
struct AppLockSettingsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = AppLockSettingsStore(channel: IOSDataChannel(channelManager: .shared))
    private let relockOptions = [0, 1, 5, 15, 30]

    var body: some View {
        Form {
            Section {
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
            } header: {
                Text(translations.get("appLockTitle", fallback: "App Lock"))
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
                            Text(minutes == 0 ? translations.get("appLockImmediately", fallback: "Immediately") : "\(minutes) \(translations.get("commonMinutesShort", fallback: "min"))").tag(minutes)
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
                Section {
                    Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                        .font(.caption)
                        .foregroundStyle(DesignTokens.semanticDanger)
                }
            }
        }
        .navigationTitle(translations.get("appLockTitle", fallback: "App Lock"))
        .task { await store.load() }
    }
}
