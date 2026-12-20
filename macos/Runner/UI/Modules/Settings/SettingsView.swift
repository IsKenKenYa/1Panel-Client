import AppleSharedUI
import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @ObservedObject var appLock: MacOSAppLockController
    @EnvironmentObject var translations: TranslationsManager
    let onOpenServers: () -> Void

    @State private var showCacheClearConfirm = false
    @State private var showAbout = false
    @State private var showLegal = false
    @State private var showStorage = false
    @State private var showFeedback = false
    @State private var showAppLockPolicy = false
    @State private var showAppLockAndMfa = false
    @State private var showStorageTransparency = false
    @State private var showSanitizedDiagnostics = false
    @State private var showAppUpdateCheck = false
    @State private var showApiProbe = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                settingsContent
            }
            .padding(.horizontal, DesignTokens.spacingLg + DesignTokens.spacingXs)
            .padding(.vertical, DesignTokens.spacingLg)
            .frame(maxWidth: 680, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
        .navigationTitle(translations.get("navSettings", fallback: "Settings"))
        .sheet(isPresented: $showAbout) {
            SettingsAboutSheet(viewModel: viewModel, translations: translations)
        }
        .sheet(isPresented: $showLegal) {
            LegalCenterView().environmentObject(translations)
        }
        .sheet(isPresented: $showStorage) {
            StorageSettingsView().environmentObject(translations)
        }
        .sheet(isPresented: $showFeedback) {
            FeedbackCenterView().environmentObject(translations)
        }
        .sheet(isPresented: $showAppLockPolicy) {
            AppLockSettingsView().environmentObject(translations)
                .frame(width: 520, height: 480)
        }
        .sheet(isPresented: $showAppLockAndMfa) {
            settingsSheetShell(title: translations.get("appLockAndMfaTitle", fallback: "App Lock & MFA")) {
                AppleSharedUI.AppLockAndMfaView(channel: MacOSDataChannel(channelManager: .shared))
            }
        }
        .sheet(isPresented: $showStorageTransparency) {
            settingsSheetShell(title: translations.get("storageTransparencyTitle", fallback: "Storage & Cache Transparency")) {
                AppleSharedUI.StorageTransparencyView(channel: MacOSDataChannel(channelManager: .shared))
            }
        }
        .sheet(isPresented: $showSanitizedDiagnostics) {
            settingsSheetShell(title: translations.get("sanitizedDiagTitle", fallback: "Diagnostic Export")) {
                AppleSharedUI.SanitizedDiagnosticsView(channel: MacOSDataChannel(channelManager: .shared))
            }
        }
        .sheet(isPresented: $showAppUpdateCheck) {
            settingsSheetShell(title: translations.get("appUpdateCheck", fallback: "Check for updates")) {
                AppleSharedUI.AppUpdateCheckView(channel: MacOSDataChannel(channelManager: .shared))
            }
        }
        .sheet(isPresented: $showApiProbe) {
            settingsSheetShell(title: translations.get("apiProbeTitle", fallback: "API Probe")) {
                AppleSharedUI.ApiProbeView(channel: MacOSDataChannel(channelManager: .shared))
            }
        }
        .alert(
            translations.get("appUpdateCheck", fallback: "Check for updates"),
            isPresented: Binding(
                get: { viewModel.updateMessage != nil },
                set: { if !$0 { viewModel.updateMessage = nil } }
            )
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) {}
        } message: {
            Text(viewModel.updateMessage ?? "")
        }
    }

    @ViewBuilder
    private var settingsContent: some View {
        // ── 通用 ────────────────────────────────────────────────────────────
        sectionHeader(translations.get("settingsGeneral", fallback: "General"))

        settingsCard {
            // 主题
            settingsRow(
                icon: "paintpalette",
                iconColor: .purple,
                title: translations.get("settingsTheme", fallback: "Theme")
            ) {
                Picker(translations.get("settingsTheme", fallback: "Theme"), selection: Binding(
                    get: { viewModel.selectedTheme },
                    set: { viewModel.updateTheme($0) }
                )) {
                    Text(translations.get("themeSystem", fallback: "System")).tag("system")
                    Text(translations.get("themeLight", fallback: "Light")).tag("light")
                    Text(translations.get("themeDark", fallback: "Dark")).tag("dark")
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            Divider().padding(.leading, 44)

            // 语言
            settingsRow(
                icon: "globe",
                iconColor: .blue,
                title: translations.get("settingsLanguage", fallback: "Language")
            ) {
                Picker(translations.get("settingsLanguage", fallback: "Language"), selection: Binding(
                    get: { viewModel.selectedLanguage },
                    set: { viewModel.updateLanguage($0) }
                )) {
                    Text(translations.get("languageSystem", fallback: "System")).tag("system")
                    Text(translations.get("languageZh", fallback: "Chinese")).tag("zh")
                    Text(translations.get("languageEn", fallback: "English")).tag("en")
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            if viewModel.showLanguageRestartHint {
                Text(translations.get("settingsLanguageRestartHint",
                                      fallback: "Restart the app to apply the language change."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 44)
                    .padding(.bottom, 8)
            }

            Divider().padding(.leading, 44)

            settingsRow(
                icon: "lock.fill",
                iconColor: .red,
                title: translations.get("settingsAppLock", fallback: "App Lock"),
                subtitle: translations.get("appLockEnableDesc",
                                           fallback: "Prompt for local authentication before opening protected content")
            ) {
                Toggle(translations.get("settingsAppLock", fallback: "App Lock"), isOn: Binding(
                    get: { appLock.isEnabled },
                    set: { appLock.setEnabled($0) }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
                .disabled(appLock.isAuthenticating)
            }

            if let error = appLock.errorMessage {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.caption)
                    .foregroundStyle(DesignTokens.semanticDanger)
                    .padding(.leading, 44)
                    .padding(.bottom, DesignTokens.spacingSm)
            }

            Divider().padding(.leading, 44)

            settingsNavRow(
                icon: "lock.rectangle",
                iconColor: DesignTokens.moduleVerification,
                title: translations.get("appLockSettingsTitle", fallback: "App Lock Policy"),
                subtitle: translations.get("appLockSettingsSubtitle", fallback: "Configure auto-lock timeout and protected modules"),
                indicator: "chevron.right"
            ) {
                showAppLockPolicy = true
            }

            Divider().padding(.leading, 44)

            settingsNavRow(
                icon: "person.badge.shield.checkmark",
                iconColor: DesignTokens.semanticSuccess,
                title: translations.get("appLockAndMfaTitle", fallback: "App Lock & MFA Status"),
                subtitle: translations.get("appLockAndMfaSubtitle", fallback: "Unified lock controls and panel MFA status"),
                indicator: "chevron.right"
            ) {
                showAppLockAndMfa = true
            }
        }

        sectionHeader(translations.get("settingsUIRenderMode", fallback: "UI Render Mode"))

        settingsCard {
            VStack(alignment: .leading, spacing: 8) {
                Picker(translations.get("settingsUIRenderMode", fallback: "UI Render Mode"), selection: Binding(
                    get: { viewModel.renderMode },
                    set: { viewModel.updateRenderMode($0) }
                )) {
                    if #available(macOS 26, *) {
                        Text(translations.get("settingsUIRenderModeAppleGlass", fallback: "Apple UI with Liquid Glass"))
                            .tag(MacOSRenderMode.native)
                    } else {
                        Text(translations.get("settingsUIRenderModeNative", fallback: "Native"))
                            .tag(MacOSRenderMode.native)
                    }
                    Text(translations.get("settingsUIRenderModeMD3", fallback: "MDUI3"))
                        .tag(MacOSRenderMode.md3)
                    Text(translations.get("settingsUIRenderModeLiquidGlass", fallback: "MDUI3 with Liquid Glass"))
                        .tag(MacOSRenderMode.liquidGlass)
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .accessibilityIdentifier("macos.settings.renderMode")

                if #available(macOS 26, *), viewModel.renderMode == .native {
                    Text(translations.get("settingsUIRenderModeAppleGlassDesc",
                                          fallback: "Uses the system Liquid Glass material in navigation and controls."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if viewModel.showRenderModeRestartHint {
                    Text(translations.get("settingsUIRenderModeRestartHint",
                                          fallback: "Restart the app to apply the UI render mode change."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        // ── 存储 ────────────────────────────────────────────────────────────
        sectionHeader(translations.get("settingsStorage", fallback: "Storage"))

        settingsCard {
            VStack(alignment: .leading, spacing: 8) {
                settingsRow(
                    icon: "internaldrive",
                    iconColor: .teal,
                    title: translations.get("settingsCacheTitle", fallback: "Cache Settings")
                ) {
                    if viewModel.isClearingCache {
                        ProgressView().scaleEffect(0.7)
                    } else {
                        Button(translations.get("settingsCacheClear", fallback: "Clear Cache")) {
                            showCacheClearConfirm = true
                        }
                        .buttonStyle(.borderless)
                        .foregroundColor(.red)
                    }
                }

                if viewModel.cacheCleared {
                    Label(translations.get("settingsCacheCleared", fallback: "Cache cleared"), systemImage: "checkmark.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 44)
                } else if let error = viewModel.cacheClearError {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.leading, 44)
                }
            }
        }
        .confirmationDialog(
            translations.get("settingsCacheClearConfirm", fallback: "Clear Cache?"),
            isPresented: $showCacheClearConfirm,
            titleVisibility: .visible
        ) {
            Button(translations.get("settingsCacheClear", fallback: "Clear"), role: .destructive) {
                viewModel.clearCache()
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {}
        } message: {
            Text(translations.get("settingsCacheClearConfirmMessage",
                                  fallback: "This will remove all memory and disk caches."))
        }

        // ── 支持与反馈 ──────────────────────────────────────────────────────
        sectionHeader(translations.get("settingsSupport", fallback: "Support & Feedback"))

        settingsCard {
            settingsNavRow(
                icon: "chart.pie",
                iconColor: DesignTokens.semanticInfo,
                title: translations.get("storageTransparencyTitle", fallback: "Storage & Cache Transparency"),
                subtitle: translations.get("storageTransparencySubtitle", fallback: "5 storage partitions, hit rate, and one-tap cleanup"),
                indicator: "chevron.right"
            ) {
                showStorageTransparency = true
            }

            Divider().padding(.leading, 44)

            settingsNavRow(
                icon: "slider.horizontal.3",
                iconColor: DesignTokens.moduleMonitoring,
                title: translations.get("settingsStoragePolicy", fallback: "Cache & Downloads"),
                subtitle: translations.get("settingsStoragePolicySubtitle", fallback: "Cache strategy, limits and download folder"),
                indicator: "chevron.right"
            ) {
                showStorage = true
            }

            Divider().padding(.leading, 44)

            settingsNavRow(
                icon: "checkmark.shield",
                iconColor: DesignTokens.semanticSuccess,
                title: translations.get("sanitizedDiagTitle", fallback: "Diagnostic Export"),
                subtitle: translations.get("sanitizedDiagSubtitle", fallback: "Sanitized error ring, breadcrumbs, preview and export"),
                indicator: "chevron.right"
            ) {
                showSanitizedDiagnostics = true
            }

            Divider().padding(.leading, 44)

            settingsNavRow(
                icon: "antenna.radiowaves.left.and.right",
                iconColor: DesignTokens.moduleMonitoring,
                title: translations.get("apiProbeTitle", fallback: "API Probe"),
                subtitle: translations.get("apiProbeSubtitle", fallback: "Verify panel reachability and latency"),
                indicator: "chevron.right"
            ) {
                showApiProbe = true
            }

            Divider().padding(.leading, 44)

            // 反馈中心 (日志预览、导出与问题报告)
            settingsNavRow(
                icon: "bubble.left.and.bubble.right",
                iconColor: DesignTokens.moduleApps,
                title: translations.get("settingsFeedbackCenterTitle", fallback: "Feedback Center"),
                subtitle: translations.get("settingsFeedbackCenterSubtitle",
                                           fallback: "Log management and issue reporting"),
                indicator: "chevron.right"
            ) {
                showFeedback = true
            }

            Divider().padding(.leading, 44)

            // 法律文件
            settingsNavRow(
                icon: "doc.text",
                iconColor: DesignTokens.moduleSettings,
                title: translations.get("settingsLegalCenterTitle", fallback: "Legal"),
                subtitle: translations.get("settingsLegalCenterSubtitle",
                                           fallback: "Privacy, terms and open-source licenses"),
                indicator: "chevron.right"
            ) {
                showLegal = true
            }

            Divider().padding(.leading, 44)

            // 检查更新
            settingsNavRow(
                icon: "arrow.triangle.2.circlepath",
                iconColor: .blue,
                title: translations.get("appUpdateCheck", fallback: "Check for updates"),
                subtitle: translations.get("appUpdateCheckSubtitle", fallback: "Inspect latest version and release notes"),
                indicator: "chevron.right"
            ) {
                showAppUpdateCheck = true
            }

            Divider().padding(.leading, 44)

            // 关于
            Button(action: { showAbout = true }) {
                settingsRowContent(
                    icon: "info.circle",
                    iconColor: .blue,
                    title: translations.get("settingsAbout", fallback: "About"),
                    subtitle: "KenPanel v\(viewModel.appVersion)",
                    trailingView: AnyView(
                        Image(systemName: "chevron.right").foregroundColor(.secondary).font(.caption)
                    )
                )
            }
            .buttonStyle(.plain)
        }

        // ── 应用 ────────────────────────────────────────────────────────────
        sectionHeader(translations.get("settingsAppSectionTitle", fallback: "App"))

        settingsCard {
            settingsNavRow(
                icon: "server.rack",
                iconColor: .green,
                title: translations.get("settingsServerManagement", fallback: "Server Management"),
                subtitle: translations.get("settingsServerManagementSubtitle",
                                           fallback: "Manage connected servers"),
                indicator: "chevron.right",
                action: onOpenServers
            )

            Divider().padding(.leading, 44)

            // GitHub
            settingsNavRow(
                icon: "chevron.left.forwardslash.chevron.right",
                iconColor: .primary,
                title: "GitHub",
                subtitle: "IsKenKenYa/1Panel-Client"
            ) {
                viewModel.openGitHub()
            }
        }

        Spacer(minLength: 32)
    }

    // ── 子组件辅助 ─────────────────────────────────────────────────────────────

    private func settingsSheetShell<Content: View>(
        title: String,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        SettingsSheetContainer(title: title, content: content)
            .environmentObject(translations)
            .environment(\.translationsProvider, translations)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundColor(.secondary)
            .accessibilityAddTraits(.isHeader)
        .padding(.top, DesignTokens.spacingLg)
        .padding(.bottom, DesignTokens.spacingXs + 2)
        .padding(.leading, DesignTokens.spacingXs)
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        // 分组卡片用系统容器色与分隔线，随深色模式与强调色自动变化；
        // 玻璃与窗台材质只出现在工具栏和侧栏，内容层保持不透明。
        .background(
            Color(nsColor: .controlBackgroundColor),
            in: RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
                .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5)
        )
    }

    private func settingsRow<Trailing: View>(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(iconColor)
                .frame(width: 18)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body)
                if let sub = subtitle {
                    Text(sub).font(.caption).foregroundColor(.secondary)
                }
            }

            Spacer()
            trailing()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private func settingsNavRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String? = nil,
        indicator: String = "arrow.up.right.square",
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            settingsRowContent(
                icon: icon,
                iconColor: iconColor,
                title: title,
                subtitle: subtitle,
                trailingView: AnyView(
                    Image(systemName: indicator)
                        .foregroundColor(.secondary)
                        .font(.caption)
                        .accessibilityHidden(true)
                )
            )
        }
        .buttonStyle(.plain)
    }

    private func settingsRowContent(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String? = nil,
        trailingView: AnyView
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(iconColor)
                .frame(width: 18)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body)
                if let sub = subtitle {
                    Text(sub).font(.caption).foregroundColor(.secondary)
                }
            }

            Spacer()
            trailingView
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}

// ── 共享视图 Sheet 容器 ──────────────────────────────────────────────────────

private struct SettingsSheetContainer<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @EnvironmentObject private var translations: TranslationsManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Button(translations.get("commonClose", fallback: "Close")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(DesignTokens.spacingLg)

            Divider()

            content()
        }
        .frame(minWidth: 600, idealWidth: 640, minHeight: 540, idealHeight: 580)
    }
}

// ── 关于 Sheet ──────────────────────────────────────────────────────────────

struct SettingsAboutSheet: View {
    let viewModel: SettingsViewModel
    let translations: TranslationsManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Spacer()
                Button(translations.get("commonClose", fallback: "Close")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .padding()
            }

            ScrollView {
                VStack(spacing: 20) {
                    // Hero
                    VStack(spacing: 10) {
                        Image(systemName: "server.rack")
                            .font(.largeTitle)
                            .foregroundStyle(.tint)
                        Text("KenPanel")
                            .font(.title.bold())
                        Text("v\(viewModel.appVersion) (\(viewModel.buildNumber))")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 8)

                    // 版本信息
                    aboutCard {
                        aboutRow(label: translations.get("appInfoVersion", fallback: "Version"),
                                 value: viewModel.appVersion)
                        Divider()
                        aboutRow(label: translations.get("appInfoBuild", fallback: "Build"),
                                 value: viewModel.buildNumber)
                        Divider()
                        aboutRow(label: translations.get("aboutWebsite", fallback: "Website"),
                                 value: "1panel.cn")
                    }

                    // 项目链接
                    aboutCard {
                        Button(action: { viewModel.openGitHub() }) {
                            HStack {
                                Image(systemName: "chevron.left.forwardslash.chevron.right")
                                Text(translations.get("aboutGithubRepo", fallback: "GitHub Repository"))
                                Spacer()
                                Image(systemName: "arrow.up.right.square").foregroundColor(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)

                        Divider()

                        Button(action: { viewModel.openIssues() }) {
                            HStack {
                                Image(systemName: "bubble.left.and.exclamationmark.bubble.right")
                                Text(translations.get("settingsFeedbackCenterTitle", fallback: "Submit Issue"))
                                Spacer()
                                Image(systemName: "arrow.up.right.square").foregroundColor(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(translations.get("aboutOpenSourceNotice", fallback: "KenPanel is open source under GPL-3.0"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .frame(width: 420, height: 480)
    }

    private func aboutCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(.horizontal, 14)
        .background(
            Color(nsColor: .controlBackgroundColor),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5)
        )
    }

    private func aboutRow(label: String, value: String) -> some View {
        HStack {
            Text(label).foregroundColor(.secondary)
            Spacer()
            Text(value).foregroundColor(.primary)
        }
        .font(.subheadline)
        .padding(.vertical, 8)
    }
}
