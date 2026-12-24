import SwiftUI

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

// MARK: - Passkey 安全会话视图

/// Passkey 与 1Panel 会话安全管理页（iOS / macOS 共享）。
public struct PasskeySecurityView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: PasskeySecurityStore

    @State private var confirmUntrusted = false
    @State private var username = ""
    @State private var password = ""
    @State private var captchaCode = ""
    @State private var entranceCode = ""
    @State private var mfaCode = ""
    @State private var newPasskeyName = ""
    @State private var pendingDeletePasskey: NativePasskeyItem?
    @State private var notice: String?

    public init(channel: any DataChannel) {
        _store = StateObject(wrappedValue: PasskeySecurityStore(channel: channel))
    }

    private func t(_ key: String, en: String, zh: String) -> String {
        let isChinese = AppleBilingualStrings.isChinese(using: translations)
        let fallback = isChinese ? zh : en
        if let translations {
            return translations.get(key, fallback: fallback)
        }
        return AppleBilingualStrings.value(for: key, isChinese: isChinese) ?? fallback
    }

    public var body: some View {
        Group {
            if store.isLoading && store.state == nil {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.state == nil {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await loadInitialState() }
                }
            } else if let state = store.state {
                formContent(state: state)
            } else {
                LoadingView()
            }
        }
        .navigationTitle(t("securitySettingsPasskeySection", en: "Passkey", zh: "Passkey"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await loadInitialState() }
                } label: {
                    Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading || store.isWorking)
                .accessibilityLabel(t("commonRefresh", en: "Refresh", zh: "刷新"))
            }
        }
        .confirmationDialog(
            t("securitySettingsPasskeyDeleteTitle", en: "Delete Passkey", zh: "删除 Passkey"),
            isPresented: Binding(
                get: { pendingDeletePasskey != nil },
                set: { if !$0 { pendingDeletePasskey = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let item = pendingDeletePasskey {
                Button(t("commonDelete", en: "Delete", zh: "删除"), role: .destructive) {
                    pendingDeletePasskey = nil
                    Task { await handleDeletePasskey(item) }
                }
            }
            Button(t("commonCancel", en: "Cancel", zh: "取消"), role: .cancel) {
                pendingDeletePasskey = nil
            }
        } message: {
            if let item = pendingDeletePasskey {
                Text(deleteConfirmMessage(for: item))
            }
        }
        .operationNotice(notice)
        .task { await loadInitialState() }
    }

    @ViewBuilder
    private func formContent(state: NativePasskeyState) -> some View {
        Form {
            if let errorMessage = store.errorMessage {
                Section {
                    HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(SemanticColors.danger)
                            .accessibilityHidden(true)
                        Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                            .font(.caption)
                            .foregroundStyle(SemanticColors.danger)
                        Spacer()
                    }
                    .padding(.vertical, SemanticColors.spacingXs / 2)
                }
            }

            statusSection(state: state)

            if state.sessionActive {
                activeSessionSection(state: state)
                registeredPasskeysSection(state: state)
                registerPasskeySection(state: state)
            } else if state.isOnePanel && state.sessionSupported {
                if !state.isTrustedHttps {
                    untrustedTransportSection
                }
                if state.mfaRequired || !state.mfaPendingSessionId.isEmpty {
                    mfaVerificationSection
                } else {
                    signInSection(state: state)
                }
            } else {
                Section(t("panelSessionSectionTitle", en: "Panel Account Session", zh: "面板账号会话")) {
                    Text(
                        t(
                            "panelSessionWebUnsupportedDesc",
                            en: "In-app panel session login is unavailable for this connection. Use the panel web entrance below.",
                            zh: "当前连接不支持应用内会话登录，请使用下方网页入口前往面板管理。"
                        )
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            webEntranceSection(state: state)
        }
        #if os(macOS)
        .formStyle(.grouped)
        #elseif os(iOS)
        .refreshable { await loadInitialState() }
        #endif
    }

    // MARK: - 状态区

    @ViewBuilder
    private func statusSection(state: NativePasskeyState) -> some View {
        let badge = passkeyBadgeInfo(for: state)
        let reason = resolvedAvailabilityReason(for: state)

        Section(t("securitySettingsPasskeySection", en: "Passkey", zh: "Passkey")) {
            if !state.serverName.isEmpty {
                InfoLine(
                    label: t("navServer", en: "Server", zh: "服务器"),
                    value: state.serverName
                )
            }
            HStack(spacing: SemanticColors.spacingSm) {
                Text(t("commonStatus", en: "Status", zh: "状态"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                StatusBadge(text: badge.text, color: badge.color)
            }
            if !reason.isEmpty {
                HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(reason)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, SemanticColors.spacingXs / 2)
            }
        }
    }

    // MARK: - 未验证传输风险确认

    private var untrustedTransportSection: some View {
        Section(t("panelSessionUntrustedTransportTitle", en: "Unverified Connection Risk", zh: "非受信任加密连接提示")) {
            HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                Image(systemName: "exclamationmark.shield.fill")
                    .foregroundStyle(SemanticColors.warning)
                    .accessibilityHidden(true)
                Text(
                    t(
                        "panelSessionUntrustedTransportConfirm",
                        en: "This server uses HTTP or allows untrusted TLS certificates. Signing in sends your panel password and session cookie without verified transport protection.",
                        zh: "当前服务器使用 HTTP 明文传输或允许未验证的 TLS 证书，登录会话将传输面板账号密码并建立管理会话，存在被拦截或中间人篡改风险。"
                    )
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, SemanticColors.spacingXs / 2)

            Toggle(
                t("panelSessionUntrustedTransportTitle", en: "Confirm unverified connection risk", zh: "确认非受信任加密连接风险"),
                isOn: $confirmUntrusted
            )
            .disabled(store.isWorking)
        }
    }

    // MARK: - 登录表单（Passkey 与密码 + 验证码）

    @ViewBuilder
    private func signInSection(state: NativePasskeyState) -> some View {
        let transportReady = state.isTrustedHttps || confirmUntrusted

        Section(t("panelSessionAuthTitle", en: "1Panel Session Login", zh: "1Panel 会话验证")) {
            if state.passkeyLoginAvailable {
                Button {
                    Task { await handlePasskeySignIn(state: state) }
                } label: {
                    if store.isWorking {
                        HStack(spacing: SemanticColors.spacingSm) {
                            ProgressView().controlSize(.small)
                            Text(t("panelSessionPasskeyLogin", en: "Sign in with Passkey", zh: "使用通行密钥登录"))
                        }
                    } else {
                        Label(
                            t("panelSessionPasskeyLogin", en: "Sign in with Passkey", zh: "使用通行密钥登录"),
                            systemImage: "person.badge.key.fill"
                        )
                    }
                }
                .prominentActionButton()
                .disabled(!transportReady || store.isWorking)
                .accessibilityLabel(t("panelSessionPasskeyLogin", en: "Sign in with Passkey", zh: "使用通行密钥登录"))
            }

            TextField(t("commonUsername", en: "Username", zh: "用户名"), text: $username)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
                .textContentType(.username)
                .disabled(store.isWorking)

            SecureField(t("commonPassword", en: "Password", zh: "密码"), text: $password)
                .textContentType(.password)
                .disabled(store.isWorking)

            TextField(
                t("panelSessionEntranceLabel", en: "Security entrance (optional)", zh: "安全入口（选填）"),
                text: $entranceCode
            )
            #if os(iOS)
            .textInputAutocapitalization(.never)
            #endif
            .autocorrectionDisabled()
            .disabled(store.isWorking)

            if state.needsCaptcha || !state.captchaImage.isEmpty {
                HStack(spacing: SemanticColors.spacingSm) {
                    CaptchaImageView(
                        base64String: state.captchaImage,
                        accessibilityLabel: t("panelSessionCaptchaLabel", en: "Verification captcha", zh: "图形验证码")
                    )
                    Spacer()
                    Button {
                        Task { await store.refreshCaptcha() }
                    } label: {
                        Label(
                            t("panelSessionCaptchaRefresh", en: "Refresh Captcha", zh: "刷新验证码"),
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .buttonStyle(.borderless)
                    .disabled(store.isWorking)
                    .accessibilityLabel(t("panelSessionCaptchaRefresh", en: "Refresh Captcha", zh: "刷新验证码"))
                }

                TextField(
                    t("panelSessionCaptchaLabel", en: "Verification answer", zh: "图形验证码结果"),
                    text: $captchaCode
                )
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
                .disabled(store.isWorking)
            }

            Button {
                Task { await handlePasswordSignIn(state: state) }
            } label: {
                if store.isWorking {
                    HStack(spacing: SemanticColors.spacingSm) {
                        ProgressView().controlSize(.small)
                        Text(t("panelSessionSignInAction", en: "Sign In", zh: "登录面板账号"))
                    }
                } else {
                    Label(
                        t("panelSessionSignInAction", en: "Sign In", zh: "登录面板账号"),
                        systemImage: "lock.open.fill"
                    )
                }
            }
            .disabled(!canSubmitPassword(state: state))
            .accessibilityLabel(t("panelSessionSignInAction", en: "Sign In", zh: "登录面板账号"))
        }
    }

    // MARK: - MFA 二次验证表单

    private var mfaVerificationSection: some View {
        Section(t("panelSessionMfaTitle", en: "Verify 2FA Code", zh: "输入二次验证码")) {
            TextField(
                t("securitySettingsMfaCodeHint", en: "Enter 6-digit code", zh: "请输入6位验证码"),
                text: $mfaCode
            )
            #if os(iOS)
            .keyboardType(.numberPad)
            #endif
            .autocorrectionDisabled()
            .textContentType(.oneTimeCode)
            .disabled(store.isWorking)

            Button {
                Task { await handleVerifyMfa() }
            } label: {
                if store.isWorking {
                    HStack(spacing: SemanticColors.spacingSm) {
                        ProgressView().controlSize(.small)
                        Text(t("authMfaVerify", en: "Verify", zh: "验证"))
                    }
                } else {
                    Label(t("authMfaVerify", en: "Verify", zh: "验证"), systemImage: "checkmark.shield.fill")
                }
            }
            .prominentActionButton()
            .disabled(store.isWorking || mfaCode.trimmingCharacters(in: .whitespacesAndNewlines).count < 6)
            .accessibilityLabel(t("authMfaVerify", en: "Verify", zh: "验证"))

            Button(role: .cancel) {
                mfaCode = ""
                Task { await store.signOut() }
            } label: {
                Text(t("commonCancel", en: "Cancel", zh: "取消"))
            }
            .disabled(store.isWorking)
        }
    }

    // MARK: - 已登录会话区

    @ViewBuilder
    private func activeSessionSection(state: NativePasskeyState) -> some View {
        Section(t("panelSessionSectionTitle", en: "Panel Account Session", zh: "面板账号会话")) {
            HStack(spacing: SemanticColors.spacingSm) {
                Image(systemName: "person.crop.circle.badge.checkmark")
                    .font(.title3)
                    .foregroundStyle(SemanticColors.success)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                    Text(state.userName.isEmpty ? "--" : state.userName)
                        .font(.subheadline.weight(.semibold))
                    if !state.serverUrl.isEmpty {
                        Text(state.serverUrl)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                StatusBadge(
                    text: t("serverOnline", en: "Active", zh: "在线"),
                    color: SemanticColors.success
                )
            }

            InfoLine(
                label: t("securityMfaEnabledLabel", en: "MFA Enabled", zh: "已启用 MFA"),
                value: state.mfaEnabled
                    ? t("systemSettingsEnabled", en: "Enabled", zh: "已启用")
                    : t("systemSettingsDisabled", en: "Disabled", zh: "禁用")
            )
            if state.mfaInterval > 0 {
                InfoLine(
                    label: t("securityMfaInterval", en: "Code Interval", zh: "动态码周期"),
                    value: "\(state.mfaInterval)s"
                )
            }

            Button(role: .destructive) {
                Task { await handleSignOut() }
            } label: {
                Label(
                    t("panelSessionSignOutAction", en: "End Session", zh: "结束会话"),
                    systemImage: "rectangle.portrait.and.arrow.right"
                )
            }
            .disabled(store.isWorking)
            .accessibilityLabel(t("panelSessionSignOutAction", en: "End Session", zh: "结束会话"))
        }
    }

    // MARK: - 已注册 Passkey 列表

    @ViewBuilder
    private func registeredPasskeysSection(state: NativePasskeyState) -> some View {
        Section(t("securitySettingsPasskeySection", en: "Passkey", zh: "Passkey")) {
            if !state.passkeysSupported {
                Text(
                    t(
                        "panelSessionPasskeyUnsupportedVersion",
                        en: "The connected panel version does not provide Passkey management endpoints.",
                        zh: "当前面板版本暂未提供 Passkey 管理接口。"
                    )
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            } else {
                if !state.passkeyLoadError.isEmpty {
                    HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(SemanticColors.danger)
                            .accessibilityHidden(true)
                        Text(AppleBilingualStrings.localizeError(state.passkeyLoadError, using: translations))
                            .font(.caption)
                            .foregroundStyle(SemanticColors.danger)
                        Spacer()
                        Button(t("commonRetry", en: "Retry", zh: "重试")) {
                            Task { await loadInitialState() }
                        }
                        .buttonStyle(.borderless)
                        .disabled(store.isLoading || store.isWorking)
                    }
                    .padding(.vertical, SemanticColors.spacingXs / 2)
                }

                if state.passkeys.isEmpty && state.passkeyLoadError.isEmpty {
                    Text(t("securitySettingsPasskeyEmpty", en: "No passkeys yet", zh: "暂无 Passkey"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(state.passkeys) { item in
                        HStack(spacing: SemanticColors.spacingMd) {
                            Image(systemName: "key.fill")
                                .foregroundStyle(SemanticColors.info)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                                Text(item.name.isEmpty ? "Passkey" : item.name)
                                    .font(.subheadline.weight(.medium))
                                if !item.createdAt.isEmpty {
                                    Text("\(t("securitySettingsPasskeyCreatedAt", en: "Created", zh: "创建时间")): \(item.createdAt)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                if !item.lastUsedAt.isEmpty {
                                    Text("\(t("securitySettingsPasskeyLastUsedAt", en: "Last used", zh: "最近使用")): \(item.lastUsedAt)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button(role: .destructive) {
                                pendingDeletePasskey = item
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .disabled(store.isWorking)
                            .accessibilityLabel(t("commonDelete", en: "Delete", zh: "删除"))
                        }
                        .padding(.vertical, SemanticColors.spacingXs / 2)
                    }
                }
            }
        }
    }

    // MARK: - 注册新 Passkey 表单

    @ViewBuilder
    private func registerPasskeySection(state: NativePasskeyState) -> some View {
        Section(t("securitySettingsPasskeyRegister", en: "Register Passkey", zh: "注册 Passkey")) {
            if state.canRegisterPasskey {
                TextField(
                    t("securitySettingsPasskeyNameHint", en: "e.g. My iPhone or Work Laptop", zh: "例如：我的 iPhone / 工作电脑"),
                    text: $newPasskeyName
                )
                .autocorrectionDisabled()
                .disabled(store.isWorking)

                Button {
                    Task { await handleRegisterPasskey() }
                } label: {
                    if store.isWorking {
                        HStack(spacing: SemanticColors.spacingSm) {
                            ProgressView().controlSize(.small)
                            Text(t("securitySettingsPasskeyRegister", en: "Register Passkey", zh: "注册 Passkey"))
                        }
                    } else {
                        Label(
                            t("securitySettingsPasskeyRegister", en: "Register Passkey", zh: "注册 Passkey"),
                            systemImage: "person.badge.key.fill"
                        )
                    }
                }
                .prominentActionButton()
                .disabled(
                    store.isWorking
                        || newPasskeyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
                .accessibilityLabel(t("securitySettingsPasskeyRegister", en: "Register Passkey", zh: "注册 Passkey"))
            } else {
                let reasonHint = !state.isHttps
                    ? t(
                        "panelSessionPasskeyHttpsRequired",
                        en: "Passkey registration requires an HTTPS panel address matching BindDomain.",
                        zh: "注册 Passkey 需要使用与 BindDomain 一致的 HTTPS 面板地址。"
                    )
                    : resolvedAvailabilityReason(for: state)
                if !reasonHint.isEmpty {
                    Text(reasonHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - 浏览器安全入口

    @ViewBuilder
    private func webEntranceSection(state: NativePasskeyState) -> some View {
        Section(t("securityMfaEntranceSectionTitle", en: "Panel Entrance", zh: "面板入口")) {
            InfoLine(
                label: t("serverUrlLabel", en: "Panel URL", zh: "面板地址"),
                value: state.serverUrl
            )
            InfoLine(
                label: t("settingsSecurityEntrance", en: "Security Entrance", zh: "安全入口"),
                value: state.securityEntrance.isEmpty ? "--" : state.securityEntrance
            )
            Button {
                Task {
                    if await store.openWebEntrance() {
                        $notice.showOperationNotice(
                            t("commonOpenedInBrowser", en: "Opened in browser", zh: "已在浏览器中打开")
                        )
                    }
                }
            } label: {
                Label(
                    t("securityMfaOpenAction", en: "Open Panel Security Settings", zh: "打开面板安全设置"),
                    systemImage: "safari"
                )
            }
            .disabled(store.isWorking || state.serverUrl.isEmpty)
            .accessibilityLabel(
                t("securityMfaOpenAction", en: "Open Panel Security Settings", zh: "打开面板安全设置")
            )
        }
    }

    // MARK: - 状态与交互辅助

    private func loadInitialState() async {
        await store.load()
        if entranceCode.isEmpty,
           let loadedEntrance = store.state?.securityEntrance,
           !loadedEntrance.isEmpty {
            entranceCode = loadedEntrance
        }
    }

    private func canSubmitPassword(state: NativePasskeyState) -> Bool {
        guard !store.isWorking else { return false }
        guard state.isTrustedHttps || confirmUntrusted else { return false }
        guard !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard !password.isEmpty else { return false }
        if state.needsCaptcha && captchaCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return false
        }
        return true
    }

    private func handlePasskeySignIn(state: NativePasskeyState) async {
        let ok = await store.signInWithPasskey(
            confirmUntrusted: state.isTrustedHttps || confirmUntrusted,
            entranceCode: entranceCode
        )
        if ok {
            $notice.showOperationNotice(t("commonOperationSuccess", en: "Signed in", zh: "操作成功"))
        }
    }

    private func handlePasswordSignIn(state: NativePasskeyState) async {
        let ok = await store.signInWithPassword(
            username: username,
            password: password,
            captcha: captchaCode,
            entranceCode: entranceCode,
            confirmUntrusted: state.isTrustedHttps || confirmUntrusted
        )
        if ok && store.state?.sessionActive == true {
            password = ""
            captchaCode = ""
            $notice.showOperationNotice(t("commonOperationSuccess", en: "Signed in", zh: "操作成功"))
        } else if store.state?.mfaRequired == true || !(store.state?.mfaPendingSessionId.isEmpty ?? true) {
            password = ""
            captchaCode = ""
            mfaCode = ""
        } else {
            captchaCode = ""
        }
    }

    private func handleVerifyMfa() async {
        let ok = await store.verifyMfa(code: mfaCode, entranceCode: entranceCode)
        if ok {
            mfaCode = ""
            $notice.showOperationNotice(t("commonOperationSuccess", en: "Verified", zh: "操作成功"))
        }
    }

    private func handleRegisterPasskey() async {
        let trimmed = newPasskeyName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let ok = await store.registerPasskey(name: trimmed)
        if ok {
            newPasskeyName = ""
            $notice.showOperationNotice(
                t("panelSessionPasskeyRegistered", en: "Passkey registered", zh: "Passkey 注册成功")
            )
        }
    }

    private func handleDeletePasskey(_ item: NativePasskeyItem) async {
        let ok = await store.deletePasskey(id: item.id)
        if ok {
            $notice.showOperationNotice(
                t("panelSessionPasskeyDeleted", en: "Passkey deleted", zh: "Passkey 已删除")
            )
        }
    }

    private func handleSignOut() async {
        let ok = await store.signOut()
        if ok {
            password = ""
            captchaCode = ""
            mfaCode = ""
            newPasskeyName = ""
            confirmUntrusted = false
            $notice.showOperationNotice(t("commonOperationSuccess", en: "Session ended", zh: "操作成功"))
        }
    }

    private func passkeyBadgeInfo(for state: NativePasskeyState) -> (text: String, color: Color) {
        if !state.isOnePanel || !state.sessionSupported {
            return (t("securitySettingsPasskeyUnsupported", en: "Unsupported", zh: "当前不支持 Passkey"), SemanticColors.neutral)
        }
        if state.canRegisterPasskey || state.passkeyLoginAvailable {
            return (t("systemSettingsEnabled", en: "Available", zh: "已启用"), SemanticColors.success)
        }
        if state.passkeySupported && state.isHttps {
            return (t("securitySettingsPasskeyLimited", en: "Limited", zh: "受限"), SemanticColors.warning)
        }
        return (t("securitySettingsPasskeyUnsupported", en: "Unavailable", zh: "当前不支持 Passkey"), SemanticColors.warning)
    }

    private func resolvedAvailabilityReason(for state: NativePasskeyState) -> String {
        switch state.issueCode {
        case "appleAssociatedDomain":
            return t(
                "panelSessionPasskeyAppleDomain",
                en: "This Apple build does not declare Associated Domains for self-hosted panel domains. Register Passkeys via the panel web entry below.",
                zh: "Apple 客户端未声明自定义面板域名的 Associated Domains，请通过下方网页入口在浏览器中注册 Passkey。"
            )
        case "androidOrigin":
            return t(
                "panelSessionPasskeyAndroidOrigin",
                en: "Android native Passkey credentials use an app-signing origin that does not match 1Panel web origin checks.",
                zh: "Android 原生通行密钥使用应用签名来源，与 1Panel Web 来源校验不兼容。"
            )
        case "windowsCustomPort":
            return t(
                "panelSessionPasskeyWindowsPort",
                en: "Windows native Passkey registration supports standard HTTPS port 443 domains only.",
                zh: "Windows 原生通行密钥仅支持标准 443 端口 HTTPS 域名。"
            )
        default:
            let trimmed = state.availabilityReason.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                return trimmed
            }
            if !state.passkeySupported {
                return t(
                    "panelSessionPasskeyUnsupportedVersion",
                    en: "The connected panel version does not provide Passkey management endpoints.",
                    zh: "当前面板版本暂未提供 Passkey 管理接口。"
                )
            }
            if !state.isHttps {
                return t(
                    "panelSessionPasskeyHttpsRequired",
                    en: "Passkey registration requires an HTTPS panel address matching BindDomain.",
                    zh: "注册 Passkey 需要使用与 BindDomain 一致的 HTTPS 面板地址。"
                )
            }
            return ""
        }
    }

    private func deleteConfirmMessage(for item: NativePasskeyItem) -> String {
        let displayName = item.name.isEmpty ? "Passkey" : item.name
        let template = t(
            "securitySettingsPasskeyDeleteMessage",
            en: "Delete passkey \"{name}\"? This action cannot be undone.",
            zh: "确认删除 Passkey \"{name}\" 吗？此操作不可撤销。"
        )
        return template.replacingOccurrences(of: "{name}", with: displayName)
    }
}

// MARK: - 验证码图片视图

private struct CaptchaImageView: View {
    let base64String: String
    let accessibilityLabel: String

    var body: some View {
        if let image = decodeCaptchaImage(base64String) {
            image
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 160, maxHeight: 48)
                .padding(SemanticColors.spacingXs)
                .background(
                    Color.white,
                    in: RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
                )
                .accessibilityLabel(accessibilityLabel)
        } else {
            RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
                .fill(SemanticColors.surface)
                .frame(width: 140, height: 44)
                .overlay {
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .accessibilityLabel(accessibilityLabel)
        }
    }
}

private func decodeCaptchaImage(_ raw: String) -> Image? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    let payload: String
    if let commaIndex = trimmed.firstIndex(of: ",") {
        payload = String(trimmed[trimmed.index(after: commaIndex)...])
    } else {
        payload = trimmed
    }
    guard let data = Data(base64Encoded: payload, options: .ignoreUnknownCharacters) else {
        return nil
    }
    #if os(iOS)
    guard let uiImage = UIImage(data: data) else { return nil }
    return Image(uiImage: uiImage)
    #elseif os(macOS)
    guard let nsImage = NSImage(data: data) else { return nil }
    return Image(nsImage: nsImage)
    #else
    return nil
    #endif
}
