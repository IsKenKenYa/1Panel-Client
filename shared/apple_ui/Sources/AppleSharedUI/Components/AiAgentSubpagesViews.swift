import SwiftUI

// MARK: - 共享文案与展示辅助

private let aiCanonicalChannelTypes: [String] = [
    "feishu",
    "telegram",
    "discord",
    "wecom",
    "dingtalk",
    "qqbot",
    "weixin",
]

private func aiSubpageText(
    _ key: String,
    en: String,
    zh: String,
    using provider: (any TranslationsProviding)?
) -> String {
    let fallback = AppleBilingualStrings.isChinese(using: provider) ? zh : en
    return AppleBilingualStrings.resolve(key, fallback: fallback, using: provider)
}

private func aiChannelDisplayTitle(
    _ type: String,
    using provider: (any TranslationsProviding)?
) -> String {
    switch type {
    case "feishu":
        return aiSubpageText("aiAgentChannelsFeishu", en: "Feishu", zh: "飞书", using: provider)
    case "telegram":
        return aiSubpageText("aiAgentChannelsTelegram", en: "Telegram", zh: "Telegram", using: provider)
    case "discord":
        return aiSubpageText("aiAgentChannelsDiscord", en: "Discord", zh: "Discord", using: provider)
    case "wecom":
        return aiSubpageText("aiAgentChannelsWecom", en: "WeCom", zh: "企业微信", using: provider)
    case "dingtalk":
        return aiSubpageText("aiAgentChannelsDingTalk", en: "DingTalk", zh: "钉钉", using: provider)
    case "qqbot":
        return aiSubpageText("aiAgentChannelsQQBot", en: "QQ Bot", zh: "QQ 机器人", using: provider)
    case "weixin":
        return aiSubpageText("aiAgentChannelsWeixin", en: "WeChat", zh: "微信", using: provider)
    default:
        return type
    }
}

private func aiChannelSymbolName(_ type: String) -> String {
    switch type {
    case "feishu": return "paperplane"
    case "telegram": return "paperplane.circle"
    case "discord": return "bubble.left.and.bubble.right"
    case "wecom": return "building.2"
    case "dingtalk": return "bell.badge"
    case "qqbot": return "message.badge"
    case "weixin": return "message"
    default: return "bubble.left"
    }
}

private func aiDmPolicyDisplayText(
    _ policy: String,
    using provider: (any TranslationsProviding)?
) -> String {
    switch policy.lowercased() {
    case "pairing":
        return aiSubpageText("aiAgentChannelsPolicyPairing", en: "Pairing", zh: "配对", using: provider)
    case "open":
        return aiSubpageText("aiAgentChannelsPolicyOpen", en: "Open", zh: "开放", using: provider)
    case "allowlist":
        return aiSubpageText("aiAgentChannelsPolicyAllowlist", en: "Allowlist", zh: "白名单", using: provider)
    case "disabled":
        return aiSubpageText("aiAgentChannelsPolicyDisabled", en: "Disabled", zh: "禁用", using: provider)
    default:
        return policy
    }
}

private struct AiSubpageErrorBanner: View {
    let message: String
    let retryTitle: String
    let onRetry: () -> Void

    var body: some View {
        Section {
            HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(SemanticColors.danger)
                    .accessibilityHidden(true)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(SemanticColors.danger)
                    .textSelection(.enabled)
                Spacer()
                Button(retryTitle, action: onRetry)
                    .buttonStyle(.borderless)
            }
        }
    }
}

// MARK: - 智能体渠道配置视图

/// 智能体渠道状态与配对审批视图（iOS 与 macOS 共用）。
public struct AiAgentChannelsView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: AiAgentChannelsStore

    private let agentName: String

    @State private var hasLoaded = false
    @State private var pairingTarget: NativeAgentChannelItem?
    @State private var pairingCodeDraft = ""
    @State private var accountIdDraft = ""
    @State private var notice: String?

    public init(
        channel: any DataChannel,
        agentId: Int,
        agentName: String,
        agentType: String = ""
    ) {
        _store = StateObject(
            wrappedValue: AiAgentChannelsStore(
                channel: channel,
                agentId: agentId,
                agentType: agentType
            )
        )
        self.agentName = agentName
    }

    private func t(_ key: String, en: String, zh: String) -> String {
        aiSubpageText(key, en: en, zh: zh, using: translations)
    }

    private var pageTitle: String {
        let base = t("aiAgentChannelsTitle", en: "Agent Channels", zh: "智能体渠道")
        return agentName.isEmpty ? base : "\(agentName) · \(base)"
    }

    /// 仅展示后端实际返回的渠道，并按标准顺序排列，不虚构不支持或未读取成功的渠道为未启用。
    private var displayChannels: [NativeAgentChannelItem] {
        let orderIndex = Dictionary(
            uniqueKeysWithValues: aiCanonicalChannelTypes.enumerated().map { ($1, $0) }
        )
        return store.channels.sorted { lhs, rhs in
            let left = orderIndex[lhs.type] ?? Int.max
            let right = orderIndex[rhs.type] ?? Int.max
            if left != right { return left < right }
            return lhs.type < rhs.type
        }
    }

    public var body: some View {
        Group {
            if store.isLoading && !hasLoaded && store.channels.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, !hasLoaded && store.channels.isEmpty {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await reload() }
                }
            } else {
                channelsList
            }
        }
        .navigationTitle(pageTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await reload() }
                } label: {
                    Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading || store.isWorking)
                .accessibilityLabel(t("commonRefresh", en: "Refresh", zh: "刷新"))
            }
        }
        .sheet(item: $pairingTarget) { target in
            pairingSheet(for: target)
        }
        .operationNotice(notice)
        .task { await reload() }
    }

    private var channelsList: some View {
        List {
            if let errorMessage = store.errorMessage {
                AiSubpageErrorBanner(
                    message: AppleBilingualStrings.localizeError(errorMessage, using: translations),
                    retryTitle: t("commonRetry", en: "Retry", zh: "重试")
                ) {
                    Task { await reload() }
                }
            }

            Section {
                ForEach(displayChannels) { item in
                    channelRow(item)
                }
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .refreshable { await reload() }
        #elseif os(macOS)
        .listStyle(.inset)
        #endif
    }

    private func channelRow(_ item: NativeAgentChannelItem) -> some View {
        VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
            HStack(spacing: SemanticColors.spacingSm) {
                Image(systemName: aiChannelSymbolName(item.type))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(aiChannelDisplayTitle(item.type, using: translations))
                    .font(.subheadline.weight(.medium))
                Spacer()
                if item.unavailable {
                    StatusBadge(
                        text: t("commonLoadFailedTitle", en: "Failed to load", zh: "加载失败"),
                        color: SemanticColors.warning
                    )
                } else {
                    StatusBadge(
                        text: item.enabled
                            ? t("aiAgentChannelsEnabled", en: "Enabled", zh: "已启用")
                            : t("aiAgentChannelsDisabled", en: "Disabled", zh: "未启用"),
                        color: item.enabled ? SemanticColors.success : SemanticColors.neutral
                    )
                }
            }

            if item.unavailable && !item.error.isEmpty {
                Text(AppleBilingualStrings.localizeError(item.error, using: translations))
                    .font(.caption)
                    .foregroundStyle(SemanticColors.danger)
            }

            if !item.dmPolicy.isEmpty {
                InfoLine(
                    label: t("aiAgentChannelsDmPolicy", en: "DM Policy", zh: "私聊策略"),
                    value: aiDmPolicyDisplayText(item.dmPolicy, using: translations)
                )
            }

            if !item.accountId.isEmpty {
                InfoLine(
                    label: t("aiAgentChannelsAccountId", en: "Account ID", zh: "账号标识"),
                    value: item.accountId
                )
            }

            if item.type != "weixin" {
                HStack {
                    Button {
                        openPairingSheet(for: item)
                    } label: {
                        Label(
                            t("aiAgentChannelsApprovePairing", en: "Approve Pairing Code", zh: "批准配对码"),
                            systemImage: "key"
                        )
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(store.isWorking)
                    .accessibilityLabel(
                        "\(aiChannelDisplayTitle(item.type, using: translations)) \(t("aiAgentChannelsApprovePairing", en: "Approve Pairing Code", zh: "批准配对码"))"
                    )
                }
                .padding(.top, SemanticColors.spacingXs / 2)
            }
        }
        .padding(.vertical, SemanticColors.spacingXs / 2)
        .contextMenu {
            if item.type != "weixin" {
                Button {
                    openPairingSheet(for: item)
                } label: {
                    Label(
                        t("aiAgentChannelsApprovePairing", en: "Approve Pairing Code", zh: "批准配对码"),
                        systemImage: "key"
                    )
                }
            }
        }
    }

    private func pairingSheet(for target: NativeAgentChannelItem) -> some View {
        NavigationStack {
            Form {
                Section {
                    InfoLine(
                        label: t("aiAgentsChannels", en: "Channel", zh: "渠道"),
                        value: aiChannelDisplayTitle(target.type, using: translations)
                    )
                    TextField(
                        t("aiAgentChannelsPairingCode", en: "Pairing Code", zh: "配对码"),
                        text: $pairingCodeDraft
                    )
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif
                    TextField(
                        t("aiAgentChannelsAccountIdOptional", en: "Account ID (optional)", zh: "账号标识（可选）"),
                        text: $accountIdDraft
                    )
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif
                }

                if let errorMessage = store.errorMessage {
                    Section {
                        Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                            .font(.caption)
                            .foregroundStyle(SemanticColors.danger)
                            .textSelection(.enabled)
                    }
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            .frame(minWidth: 420, minHeight: 240)
            #endif
            .navigationTitle(t("aiAgentChannelsApprovePairing", en: "Approve Pairing Code", zh: "批准配对码"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t("commonCancel", en: "Cancel", zh: "取消")) {
                        pairingTarget = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t("commonConfirm", en: "Confirm", zh: "确认")) {
                        Task { await submitPairing(for: target) }
                    }
                    .disabled(
                        store.isWorking
                            || pairingCodeDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }
            }
        }
    }

    private func openPairingSheet(for item: NativeAgentChannelItem) {
        pairingCodeDraft = ""
        accountIdDraft = item.accountId
        store.errorMessage = nil
        pairingTarget = item
    }

    private func submitPairing(for target: NativeAgentChannelItem) async {
        let trimmedAccountId = accountIdDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let ok = await store.approvePairing(
            channelType: target.type,
            code: pairingCodeDraft,
            accountId: trimmedAccountId.isEmpty ? nil : trimmedAccountId
        )
        if ok {
            pairingTarget = nil
            pairingCodeDraft = ""
            $notice.showOperationNotice(
                t("aiAgentsPairingApproveSuccess", en: "Pairing approved", zh: "配对审批成功")
            )
        }
    }

    private func reload() async {
        await store.load()
        if store.errorMessage == nil || !store.channels.isEmpty {
            hasLoaded = true
        }
    }
}

// MARK: - 智能体插件与技能视图

/// 智能体插件或技能管理视图：支持已安装列表管理与市场搜索安装（iOS 与 macOS 共用）。
public struct AiAgentExtensionsView: View {
    private enum Segment: String, CaseIterable, Identifiable {
        case installed
        case market

        var id: String { rawValue }
    }

    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: AiAgentExtensionsStore

    private let channel: any DataChannel
    private let agentName: String
    private let pluginsMode: Bool

    @State private var selectedSegment: Segment = .installed
    @State private var searchKeyword = ""
    @State private var selectedSkillSource: String
    @State private var hasSearchedMarket = false
    @State private var pendingUninstall: NativeAgentExtensionItem?
    @State private var activeTaskLog: NativeExtensionTaskHandle?
    @State private var notice: String?

    public init(
        channel: any DataChannel,
        agentId: Int,
        agentName: String,
        agentType: String,
        pluginsMode: Bool
    ) {
        let initialStore = AiAgentExtensionsStore(
            channel: channel,
            agentId: agentId,
            agentType: agentType,
            pluginsMode: pluginsMode
        )
        _store = StateObject(wrappedValue: initialStore)
        self.channel = channel
        self.agentName = agentName
        self.pluginsMode = pluginsMode
        _selectedSkillSource = State(initialValue: initialStore.skillSources.first ?? "official")
    }

    private var isHermesAgent: Bool {
        store.agentType.lowercased().contains("hermes")
    }

    private func isBundledPlugin(_ item: NativeAgentExtensionItem) -> Bool {
        pluginsMode && item.source.lowercased() == "bundled"
    }

    private func supportsSkillToggle() -> Bool {
        !pluginsMode && !isHermesAgent
    }

    private func supportsUninstall(_ item: NativeAgentExtensionItem) -> Bool {
        if pluginsMode {
            return !isBundledPlugin(item)
        }
        return isHermesAgent && item.uninstallable
    }

    private func t(_ key: String, en: String, zh: String) -> String {
        aiSubpageText(key, en: en, zh: zh, using: translations)
    }

    private var pageTitle: String {
        let base = pluginsMode
            ? t("aiAgentPluginsTitle", en: "Agent Plugins", zh: "智能体插件")
            : t("aiAgentsSkills", en: "Skills", zh: "技能")
        return agentName.isEmpty ? base : "\(agentName) · \(base)"
    }

    public var body: some View {
        VStack(spacing: 0) {
            Picker(pageTitle, selection: $selectedSegment) {
                Text(
                    pluginsMode
                        ? t("aiAgentInstalledPlugins", en: "Installed Plugins", zh: "已安装插件")
                        : t("aiAgentSkillsTitle", en: "Installed Skills", zh: "已安装技能")
                ).tag(Segment.installed)
                Text(
                    pluginsMode
                        ? t("aiAgentPluginMarket", en: "Plugin Market", zh: "插件市场")
                        : t("aiAgentSkillMarket", en: "Skill Market", zh: "技能市场")
                ).tag(Segment.market)
            }
            .pickerStyle(.segmented)
            #if os(macOS)
            .frame(maxWidth: 360)
            #endif
            .padding(.horizontal, SemanticColors.spacingLg)
            .padding(.vertical, SemanticColors.spacingSm)

            if selectedSegment == .installed {
                installedContent
            } else {
                marketContent
            }
        }
        .navigationTitle(pageTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                if store.isWorking {
                    ProgressView()
                        .controlSize(.small)
                }
                Button {
                    Task {
                        if selectedSegment == .installed {
                            await store.loadInstalled()
                        } else if !searchKeyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            await triggerMarketSearch()
                        } else {
                            await store.loadInstalled()
                        }
                    }
                } label: {
                    Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading || store.isWorking)
                .accessibilityLabel(t("commonRefresh", en: "Refresh", zh: "刷新"))
            }
        }
        .confirmationDialog(
            pluginsMode
                ? t("aiAgentPluginUninstall", en: "Uninstall Plugin", zh: "卸载插件")
                : t("aiAgentSkillsUninstall", en: "Uninstall Skill", zh: "卸载技能"),
            isPresented: Binding(
                get: { pendingUninstall != nil },
                set: { if !$0 { pendingUninstall = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let item = pendingUninstall {
                Button(
                    t("aiAgentPluginUninstall", en: "Uninstall", zh: "卸载"),
                    role: .destructive
                ) {
                    pendingUninstall = nil
                    Task { await performExtensionAction(item: item, action: "uninstall") }
                }
            }
            Button(t("commonCancel", en: "Cancel", zh: "取消"), role: .cancel) {
                pendingUninstall = nil
            }
        } message: {
            if let item = pendingUninstall {
                Text(
                    pluginsMode
                        ? item.name
                        : "\(item.name)\n\(t("aiAgentSkillsUninstallConfirm", en: "Uninstall this skill from the agent?", zh: "从这个智能体卸载该技能？"))"
                )
            }
        }
        .sheet(item: $activeTaskLog, onDismiss: {
            Task { await store.loadInstalled() }
        }) { handle in
            NativeExtensionTaskLogSheet(
                channel: channel,
                taskHandle: handle
            )
        }
        .operationNotice(notice)
        .task { await store.loadInstalled() }
    }

    @ViewBuilder
    private var installedContent: some View {
        if store.isLoading && store.installed.isEmpty {
            LoadingView()
        } else if let errorMessage = store.errorMessage, store.installed.isEmpty {
            ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                Task { await store.loadInstalled() }
            }
        } else if store.installed.isEmpty {
            EmptyStateView(
                icon: pluginsMode ? "puzzlepiece.extension" : "sparkles",
                message: pluginsMode
                    ? t("aiAgentPluginsEmpty", en: "No installed plugins", zh: "暂无已安装插件")
                    : t("aiAgentSkillsEmpty", en: "No installed skills", zh: "没有已安装技能")
            ) {
                Button {
                    Task { await store.loadInstalled() }
                } label: {
                    Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }
        } else {
            List {
                if let errorMessage = store.errorMessage {
                    AiSubpageErrorBanner(
                        message: AppleBilingualStrings.localizeError(errorMessage, using: translations),
                        retryTitle: t("commonRetry", en: "Retry", zh: "重试")
                    ) {
                        Task { await store.loadInstalled() }
                    }
                }

                ForEach(store.installed) { item in
                    installedRow(item)
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            .refreshable { await store.loadInstalled() }
            #elseif os(macOS)
            .listStyle(.inset)
            #endif
        }
    }

    private func installedRow(_ item: NativeAgentExtensionItem) -> some View {
        let canToggle = pluginsMode || supportsSkillToggle()
        let canUpgrade = pluginsMode && !isBundledPlugin(item)
        let canUninstall = supportsUninstall(item)

        return VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
            HStack(spacing: SemanticColors.spacingSm) {
                Text(item.name)
                    .font(.subheadline.weight(.medium))
                Spacer()
                if canToggle {
                    StatusBadge(
                        text: item.enabled
                            ? t("aiAgentChannelsEnabled", en: "Enabled", zh: "已启用")
                            : t("aiAgentChannelsDisabled", en: "Disabled", zh: "未启用"),
                        color: item.enabled ? SemanticColors.success : SemanticColors.neutral
                    )
                }
            }

            let meta = [item.version, item.source].filter { !$0.isEmpty }.joined(separator: " · ")
            if !meta.isEmpty {
                Text(meta)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }

            if !item.description.isEmpty {
                Text(item.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            if canToggle || canUpgrade || canUninstall {
                ScrollView(.horizontal) {
                    HStack(spacing: SemanticColors.spacingSm) {
                        if canToggle {
                            Button {
                                Task {
                                    await performExtensionAction(
                                        item: item,
                                        action: item.enabled ? "disable" : "enable"
                                    )
                                }
                            } label: {
                                Label(
                                    item.enabled
                                        ? t("cronjobsDisableAction", en: "Disable", zh: "禁用")
                                        : t("commonEnable", en: "Enable", zh: "启用"),
                                    systemImage: item.enabled ? "pause.circle" : "play.circle"
                                )
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(store.isWorking)
                        }

                        if canUpgrade {
                            Button {
                                Task { await performExtensionAction(item: item, action: "update") }
                            } label: {
                                Label(
                                    t("aiAgentPluginUpgrade", en: "Upgrade", zh: "升级"),
                                    systemImage: "arrow.up.circle"
                                )
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(store.isWorking)
                        }

                        if canUninstall {
                            Button(role: .destructive) {
                                pendingUninstall = item
                            } label: {
                                Label(
                                    t("aiAgentPluginUninstall", en: "Uninstall", zh: "卸载"),
                                    systemImage: "trash"
                                )
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(store.isWorking)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .padding(.top, SemanticColors.spacingXs / 2)
            }
        }
        .padding(.vertical, SemanticColors.spacingXs / 2)
        .contextMenu {
            if canToggle {
                Button {
                    Task {
                        await performExtensionAction(
                            item: item,
                            action: item.enabled ? "disable" : "enable"
                        )
                    }
                } label: {
                    Label(
                        item.enabled
                            ? t("cronjobsDisableAction", en: "Disable", zh: "禁用")
                            : t("commonEnable", en: "Enable", zh: "启用"),
                        systemImage: item.enabled ? "pause.circle" : "play.circle"
                    )
                }
            }

            if canUpgrade {
                Button {
                    Task { await performExtensionAction(item: item, action: "update") }
                } label: {
                    Label(
                        t("aiAgentPluginUpgrade", en: "Upgrade", zh: "升级"),
                        systemImage: "arrow.up.circle"
                    )
                }
            }

            if canUninstall {
                if canToggle || canUpgrade {
                    Divider()
                }
                Button(role: .destructive) {
                    pendingUninstall = item
                } label: {
                    Label(
                        t("aiAgentPluginUninstall", en: "Uninstall", zh: "卸载"),
                        systemImage: "trash"
                    )
                }
            }
        }
    }

    private var marketContent: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: SemanticColors.spacingSm) {
                HStack(spacing: SemanticColors.spacingSm) {
                    TextField(
                        pluginsMode
                            ? t("aiAgentPluginSearchHint", en: "Search market plugins", zh: "搜索市场插件")
                            : t("aiAgentsSkillSearchHint", en: "Search skills", zh: "搜索技能"),
                        text: $searchKeyword
                    )
                    .textFieldStyle(.roundedBorder)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif
                    .submitLabel(.search)
                    .onSubmit {
                        Task { await triggerMarketSearch() }
                    }

                    Button {
                        Task { await triggerMarketSearch() }
                    } label: {
                        Label(t("commonSearch", en: "Search", zh: "搜索"), systemImage: "magnifyingglass")
                    }
                    .prominentActionButton()
                    .disabled(
                        store.isLoading
                            || store.isWorking
                            || searchKeyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }

                if !pluginsMode {
                    HStack(spacing: SemanticColors.spacingSm) {
                        Text(t("aiAgentSkillSource", en: "Source", zh: "技能来源"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Picker(
                            t("aiAgentSkillSource", en: "Source", zh: "技能来源"),
                            selection: $selectedSkillSource
                        ) {
                            ForEach(store.skillSources, id: \.self) { source in
                                Text(source).tag(source)
                            }
                        }
                        .labelsHidden()
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, SemanticColors.spacingLg)
            .padding(.bottom, SemanticColors.spacingSm)

            Divider()

            if store.isLoading {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.market.isEmpty {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await triggerMarketSearch() }
                }
            } else if store.market.isEmpty {
                EmptyStateView(
                    icon: "magnifyingglass",
                    message: hasSearchedMarket
                        ? t("commonEmpty", en: "No data", zh: "暂无数据")
                        : (pluginsMode
                            ? t("aiAgentPluginMarketEmpty", en: "Search the market to find plugins", zh: "搜索市场以发现插件")
                            : t("aiAgentSkillMarketEmpty", en: "Search the market to find skills", zh: "搜索市场以发现技能"))
                )
            } else {
                List {
                    if let errorMessage = store.errorMessage {
                        AiSubpageErrorBanner(
                            message: AppleBilingualStrings.localizeError(errorMessage, using: translations),
                            retryTitle: t("commonRetry", en: "Retry", zh: "重试")
                        ) {
                            Task { await triggerMarketSearch() }
                        }
                    }

                    ForEach(store.market) { item in
                        marketRow(item)
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #elseif os(macOS)
                .listStyle(.inset)
                #endif
            }
        }
    }

    private func marketRow(_ item: NativeAgentExtensionItem) -> some View {
        HStack(alignment: .top, spacing: SemanticColors.spacingMd) {
            VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
                Text(item.name)
                    .font(.subheadline.weight(.medium))

                let meta = [item.version, item.source].filter { !$0.isEmpty }.joined(separator: " · ")
                if !meta.isEmpty {
                    Text(meta)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }

                if !item.description.isEmpty {
                    Text(item.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }

            Spacer()

            Button {
                Task { await installMarketItem(item) }
            } label: {
                Label(t("aiAgentsInstall", en: "Install", zh: "安装"), systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(store.isWorking)
            .accessibilityLabel("\(t("aiAgentsInstall", en: "Install", zh: "安装")) \(item.name)")
        }
        .padding(.vertical, SemanticColors.spacingXs / 2)
    }

    private func triggerMarketSearch() async {
        let trimmed = searchKeyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        hasSearchedMarket = true
        await store.searchMarket(
            keyword: trimmed,
            source: pluginsMode ? "" : selectedSkillSource
        )
    }

    private func installMarketItem(_ item: NativeAgentExtensionItem) async {
        let outcome = await store.installWithTask(
            item: item,
            fallbackSource: pluginsMode ? "" : selectedSkillSource
        )
        guard outcome.succeeded else { return }
        if let taskId = outcome.taskId, !taskId.isEmpty {
            activeTaskLog = NativeExtensionTaskHandle(
                taskId: taskId,
                title: "\(t("aiAgentsInstall", en: "Install", zh: "安装")) · \(item.name)"
            )
        } else {
            $notice.showOperationNotice(
                t("commonOperationSuccess", en: "Operation succeeded", zh: "操作成功")
            )
        }
    }

    private func performExtensionAction(item: NativeAgentExtensionItem, action: String) async {
        let outcome = await store.operateWithTask(item: item, action: action)
        guard outcome.succeeded else { return }
        if let taskId = outcome.taskId, !taskId.isEmpty {
            activeTaskLog = NativeExtensionTaskHandle(
                taskId: taskId,
                title: "\(item.name) (\(action))"
            )
        } else {
            $notice.showOperationNotice(
                t("commonOperationSuccess", en: "Operation succeeded", zh: "操作成功")
            )
        }
    }
}

// MARK: - 后台任务实时日志追踪弹窗

private struct NativeExtensionTaskHandle: Identifiable, Equatable {
    let taskId: String
    let title: String

    var id: String { taskId }
}

private struct NativeExtensionTaskLogSheet: View {
    @Environment(\.translationsProvider) private var translations
    @Environment(\.dismiss) private var dismiss

    let channel: any DataChannel
    let taskHandle: NativeExtensionTaskHandle

    @State private var lines: [String] = []
    @State private var taskStatus: String = "Executing"
    @State private var isLoading = false
    @State private var loadError: String?
    @State private var consecutiveReadFailures = 0

    private func t(_ key: String, en: String, zh: String) -> String {
        aiSubpageText(key, en: en, zh: zh, using: translations)
    }

    private var isTerminalStatus: Bool {
        let lowered = taskStatus.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return lowered == "success" || lowered == "failed" || lowered == "canceled" || lowered == "cancelled"
    }

    private var isPollingPausedByError: Bool {
        loadError != nil && consecutiveReadFailures >= 3
    }

    private var statusColor: Color {
        if loadError != nil {
            return SemanticColors.warning
        }
        let lowered = taskStatus.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch lowered {
        case "success": return SemanticColors.success
        case "failed", "canceled", "cancelled": return SemanticColors.danger
        default: return SemanticColors.info
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section(t("operationsTaskLogDetailTitle", en: "Task Log Detail", zh: "任务日志详情")) {
                    InfoLine(
                        label: t("logsTaskDetailIdLabel", en: "Task ID", zh: "任务编号"),
                        value: taskHandle.taskId
                    )
                    HStack {
                        Text(t("logsTaskDetailStatusLabel", en: "Status", zh: "状态"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        HStack(spacing: SemanticColors.spacingXs) {
                            if !isTerminalStatus && !isPollingPausedByError {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            StatusBadge(
                                text: loadError != nil
                                    ? t("commonLoadFailedTitle", en: "Failed to load", zh: "加载失败")
                                    : (taskStatus.isEmpty ? "Executing" : taskStatus),
                                color: statusColor
                            )
                        }
                    }
                }

                if let loadError {
                    Section {
                        HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                            Text(AppleBilingualStrings.localizeError(loadError, using: translations))
                                .font(.caption)
                                .foregroundStyle(SemanticColors.danger)
                            Spacer()
                            Button(t("commonRetry", en: "Retry", zh: "重试")) {
                                consecutiveReadFailures = 0
                                Task { await pollUntilTerminal() }
                            }
                            .buttonStyle(.borderless)
                            .disabled(isLoading)
                        }
                    }
                }

                Section(t("logsTaskOpenDetailAction", en: "Log Output", zh: "任务日志")) {
                    if lines.isEmpty {
                        Text(
                            isTerminalStatus
                                ? t("commonEmpty", en: "No data", zh: "暂无数据")
                                : (loadError != nil
                                    ? t("logsTaskDetailLoadFailed", en: "Failed to load task log content.", zh: "加载任务日志内容失败。")
                                    : t("commonLoading", en: "Waiting for task output...", zh: "正在等待任务日志输出..."))
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    } else {
                        Text(verbatim: lines.joined(separator: "\n"))
                            .font(.system(.caption2, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            #elseif os(macOS)
            .listStyle(.inset)
            .frame(minWidth: 520, minHeight: 400)
            #endif
            .navigationTitle(taskHandle.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t("commonClose", en: "Close", zh: "关闭")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .automatic) {
                    Button {
                        consecutiveReadFailures = 0
                        Task { await pollOnce() }
                    } label: {
                        Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                    }
                    .disabled(isLoading)
                }
            }
        }
        .task(id: taskHandle.taskId) {
            await pollUntilTerminal()
        }
    }

    private func pollUntilTerminal() async {
        while !Task.isCancelled {
            await pollOnce()
            if isTerminalStatus || isPollingPausedByError {
                break
            }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
        }
    }

    private func pollOnce() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "getTaskLogContent",
                arguments: [
                    "taskId": taskHandle.taskId,
                    "page": 1,
                    "pageSize": 200,
                ]
            )
            guard let dict = raw as? [String: Any] else {
                consecutiveReadFailures += 1
                loadError = t("logsTaskDetailLoadFailed", en: "Failed to load task log content.", zh: "加载任务日志内容失败。")
                return
            }
            let readError = dpString(dict["loadError"]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !readError.isEmpty {
                consecutiveReadFailures += 1
                loadError = readError
                return
            }
            consecutiveReadFailures = 0
            loadError = nil
            let status = dpString(dict["taskStatus"]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !status.isEmpty {
                taskStatus = status
            }
            if let rawLines = dict["lines"] as? [Any] {
                lines = rawLines.compactMap { $0 as? String }
            }
        } catch is CancellationError {
            return
        } catch {
            consecutiveReadFailures += 1
            loadError = error.localizedDescription
        }
    }
}

// MARK: - Hermes 聊天会话视图

/// Hermes 聊天会话列表、重命名与删除视图（iOS 与 macOS 共用）。
public struct AiHermesSessionsView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: AiHermesSessionsStore

    private let agentName: String

    @State private var renameTarget: NativeHermesSessionItem?
    @State private var renameDraft = ""
    @State private var pendingDelete: NativeHermesSessionItem?
    @State private var notice: String?

    public init(channel: any DataChannel, agentId: Int, agentName: String) {
        _store = StateObject(wrappedValue: AiHermesSessionsStore(channel: channel, agentId: agentId))
        self.agentName = agentName
    }

    private func t(_ key: String, en: String, zh: String) -> String {
        aiSubpageText(key, en: en, zh: zh, using: translations)
    }

    private var pageTitle: String {
        let base = t("aiHermesSessionsTitle", en: "Chat Sessions", zh: "聊天会话")
        return agentName.isEmpty ? base : "\(agentName) · \(base)"
    }

    public var body: some View {
        Group {
            if store.isLoading && store.sessions.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.sessions.isEmpty {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await store.load() }
                }
            } else if store.sessions.isEmpty {
                EmptyStateView(
                    icon: "bubble.left.and.bubble.right",
                    message: t("aiHermesSessionsEmpty", en: "No chat sessions", zh: "没有聊天会话")
                ) {
                    Button {
                        Task { await store.load() }
                    } label: {
                        Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                sessionsList
            }
        }
        .navigationTitle(pageTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                if store.isWorking {
                    ProgressView()
                        .controlSize(.small)
                }
                Button {
                    Task { await store.load() }
                } label: {
                    Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading || store.isWorking)
                .accessibilityLabel(t("commonRefresh", en: "Refresh", zh: "刷新"))
            }
        }
        .sheet(item: $renameTarget) { session in
            renameSheet(for: session)
        }
        .confirmationDialog(
            t("aiHermesSessionsDeleteConfirm", en: "Delete this chat session?", zh: "删除这个聊天会话？"),
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let session = pendingDelete {
                Button(t("commonDelete", en: "Delete", zh: "删除"), role: .destructive) {
                    pendingDelete = nil
                    Task {
                        let ok = await store.delete(id: session.id)
                        if ok {
                            $notice.showOperationNotice(
                                t("commonDeleteSuccess", en: "Deleted", zh: "已删除")
                            )
                        }
                    }
                }
            }
            Button(t("commonCancel", en: "Cancel", zh: "取消"), role: .cancel) {
                pendingDelete = nil
            }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }

    private var sessionsList: some View {
        List {
            if let errorMessage = store.errorMessage {
                AiSubpageErrorBanner(
                    message: AppleBilingualStrings.localizeError(errorMessage, using: translations),
                    retryTitle: t("commonRetry", en: "Retry", zh: "重试")
                ) {
                    Task { await store.load() }
                }
            }

            ForEach(store.sessions) { session in
                sessionRow(session)
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .refreshable { await store.load() }
        #elseif os(macOS)
        .listStyle(.inset)
        #endif
    }

    private func sessionRow(_ session: NativeHermesSessionItem) -> some View {
        let displayTitle = session.title.isEmpty ? session.id : session.title
        let rawTimestamp = session.lastActive.isEmpty ? session.updatedAt : session.lastActive
        let formattedTime = TimestampFormat.display(rawTimestamp)
        let modelOrSource = [session.model, session.source].filter { !$0.isEmpty }.joined(separator: " · ")

        return VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
            HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                    Text(displayTitle)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)

                    if !modelOrSource.isEmpty {
                        Text(modelOrSource)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                StatusBadge(
                    text: "\(session.messageCount) \(t("aiHermesMessagesUnit", en: "msgs", zh: "条消息"))",
                    color: SemanticColors.info
                )
            }

            if !formattedTime.isEmpty {
                Text(formattedTime)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: SemanticColors.spacingSm) {
                Button {
                    openRenameSheet(for: session)
                } label: {
                    Label(t("aiHermesSessionsRename", en: "Rename Session", zh: "重命名会话"), systemImage: "pencil")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(store.isWorking)

                Button(role: .destructive) {
                    pendingDelete = session
                } label: {
                    Label(t("commonDelete", en: "Delete", zh: "删除"), systemImage: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(store.isWorking)
            }
            .padding(.top, SemanticColors.spacingXs / 2)
        }
        .padding(.vertical, SemanticColors.spacingXs / 2)
        .contextMenu {
            Button {
                openRenameSheet(for: session)
            } label: {
                Label(t("aiHermesSessionsRename", en: "Rename Session", zh: "重命名会话"), systemImage: "pencil")
            }

            Button(role: .destructive) {
                pendingDelete = session
            } label: {
                Label(t("commonDelete", en: "Delete", zh: "删除"), systemImage: "trash")
            }
        }
        #if os(iOS)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                pendingDelete = session
            } label: {
                Label(t("commonDelete", en: "Delete", zh: "删除"), systemImage: "trash")
            }

            Button {
                openRenameSheet(for: session)
            } label: {
                Label(t("aiHermesSessionsRename", en: "Rename", zh: "重命名"), systemImage: "pencil")
            }
            .tint(.blue)
        }
        #endif
    }

    private func renameSheet(for session: NativeHermesSessionItem) -> some View {
        NavigationStack {
            Form {
                Section {
                    TextField(
                        t("aiHermesSessionsTitleField", en: "Session Title", zh: "会话标题"),
                        text: $renameDraft
                    )
                }

                if let errorMessage = store.errorMessage {
                    Section {
                        Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                            .font(.caption)
                            .foregroundStyle(SemanticColors.danger)
                            .textSelection(.enabled)
                    }
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            .frame(minWidth: 400, minHeight: 200)
            #endif
            .navigationTitle(t("aiHermesSessionsRename", en: "Rename Session", zh: "重命名会话"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t("commonCancel", en: "Cancel", zh: "取消")) {
                        renameTarget = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t("commonSave", en: "Save", zh: "保存")) {
                        Task { await submitRename(for: session) }
                    }
                    .disabled(
                        store.isWorking
                            || renameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }
            }
        }
    }

    private func openRenameSheet(for session: NativeHermesSessionItem) {
        renameDraft = session.title.isEmpty ? session.id : session.title
        store.errorMessage = nil
        renameTarget = session
    }

    private func submitRename(for session: NativeHermesSessionItem) async {
        let ok = await store.rename(id: session.id, title: renameDraft)
        if ok {
            renameTarget = nil
            $notice.showOperationNotice(
                t("commonSaveSuccess", en: "Saved", zh: "已保存")
            )
        }
    }
}

// MARK: - AI 智能体工作区视图

/// AI 智能体列表与子页入口工作区（iOS 与 macOS 共用，macOS AIView 智能体页签直接复用）。
public struct AiAgentsWorkspaceView: View {
    private enum ActiveSheet: Identifiable {
        case channels(NativeAiAgentSummary)
        case plugins(NativeAiAgentSummary)
        case skills(NativeAiAgentSummary)
        case hermesSessions(NativeAiAgentSummary)

        var id: String {
            switch self {
            case .channels(let agent): return "channels-\(agent.id)"
            case .plugins(let agent): return "plugins-\(agent.id)"
            case .skills(let agent): return "skills-\(agent.id)"
            case .hermesSessions(let agent): return "hermes-sessions-\(agent.id)"
            }
        }
    }

    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: AiAgentsWorkspaceStore

    private let channel: any DataChannel

    @State private var activeSheet: ActiveSheet?
    @State private var pendingDelete: NativeAiAgentSummary?
    @State private var notice: String?

    public init(channel: any DataChannel) {
        self.channel = channel
        _store = StateObject(wrappedValue: AiAgentsWorkspaceStore(channel: channel))
    }

    private func t(_ key: String, en: String, zh: String) -> String {
        aiSubpageText(key, en: en, zh: zh, using: translations)
    }

    public var body: some View {
        Group {
            if store.isLoading && store.agents.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.agents.isEmpty {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await store.load() }
                }
            } else if store.agents.isEmpty {
                EmptyStateView(
                    icon: "person.crop.circle.badge.questionmark",
                    message: t("aiAgentsNoAgents", en: "No agents found", zh: "暂无 Agent"),
                    description: t(
                        "aiAgentsNoAgentsDesc",
                        en: "Created agents appear here with their status and details.",
                        zh: "创建 Agent 后可以在这里查看状态与详情。"
                    )
                ) {
                    Button {
                        Task { await store.load() }
                    } label: {
                        Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                agentsList
            }
        }
        #if os(iOS)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await store.load() }
                } label: {
                    Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading || store.isWorking)
                .accessibilityLabel(t("commonRefresh", en: "Refresh", zh: "刷新"))
            }
        }
        #endif
        .sheet(item: $activeSheet) { sheet in
            NavigationStack {
                sheetDestination(sheet)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(t("commonClose", en: "Done", zh: "关闭")) {
                                activeSheet = nil
                            }
                        }
                    }
            }
            #if os(macOS)
            .frame(minWidth: 620, minHeight: 500)
            #endif
        }
        .confirmationDialog(
            t("deleteConfirmTitle", en: "Confirm Deletion", zh: "确认删除"),
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let agent = pendingDelete {
                Button(t("commonDelete", en: "Delete", zh: "删除"), role: .destructive) {
                    pendingDelete = nil
                    Task { await deleteAgent(agent) }
                }
            }
            Button(t("commonCancel", en: "Cancel", zh: "取消"), role: .cancel) {
                pendingDelete = nil
            }
        } message: {
            if let agent = pendingDelete {
                Text(
                    "\(agent.name)\n\(t("deleteCannotUndoMessage", en: "This action cannot be undone.", zh: "此操作无法撤销。"))"
                )
            }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }

    private var agentsList: some View {
        List {
            if let errorMessage = store.errorMessage {
                AiSubpageErrorBanner(
                    message: AppleBilingualStrings.localizeError(errorMessage, using: translations),
                    retryTitle: t("commonRetry", en: "Retry", zh: "重试")
                ) {
                    Task { await store.load() }
                }
            }

            Section {
                ForEach(store.agents) { agent in
                    agentRow(agent)
                }
            } header: {
                HStack {
                    Text(t("aiAgentsTitle", en: "AI Agents", zh: "AI 智能体"))
                    Spacer()
                    if store.isWorking {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Button {
                        Task { await store.load() }
                    } label: {
                        Label(t("commonRefresh", en: "Refresh", zh: "刷新"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.borderless)
                    .disabled(store.isLoading || store.isWorking)
                    .accessibilityLabel(t("commonRefresh", en: "Refresh", zh: "刷新"))
                }
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .refreshable { await store.load() }
        #elseif os(macOS)
        .listStyle(.inset)
        #endif
    }

    private func agentRow(_ agent: NativeAiAgentSummary) -> some View {
        VStack(alignment: .leading, spacing: SemanticColors.spacingSm) {
            HStack(spacing: SemanticColors.spacingSm) {
                Text(agent.name)
                    .font(.subheadline.weight(.medium))
                Spacer()
                if !agent.status.isEmpty {
                    StatusBadge(
                        text: agent.status,
                        color: StatusPalette.appStatus(agent.status)
                    )
                }
            }

            let primaryMeta = [agent.agentType, agent.appVersion].filter { !$0.isEmpty }
            let modelMeta = [agent.providerName, agent.model].filter { !$0.isEmpty }

            if !primaryMeta.isEmpty || !modelMeta.isEmpty {
                VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                    if !primaryMeta.isEmpty {
                        HStack(spacing: SemanticColors.spacingMd) {
                            if !agent.agentType.isEmpty {
                                Label(agent.agentType, systemImage: "cpu")
                            }
                            if !agent.appVersion.isEmpty {
                                Label(agent.appVersion, systemImage: "tag")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    if !modelMeta.isEmpty {
                        HStack(spacing: SemanticColors.spacingMd) {
                            if !agent.providerName.isEmpty {
                                Label(agent.providerName, systemImage: "building.2")
                            }
                            if !agent.model.isEmpty {
                                Label(agent.model, systemImage: "brain")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
            }

            ScrollView(.horizontal) {
                HStack(spacing: SemanticColors.spacingSm) {
                    Button {
                        activeSheet = .channels(agent)
                    } label: {
                        Label(
                            t("aiAgentsChannels", en: "Channels", zh: "渠道"),
                            systemImage: "bubble.left.and.bubble.right"
                        )
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    if supportsPlugins(agent) {
                        Button {
                            activeSheet = .plugins(agent)
                        } label: {
                            Label(
                                t("aiAgentPluginsTitle", en: "Plugins", zh: "智能体插件"),
                                systemImage: "puzzlepiece.extension"
                            )
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Button {
                        activeSheet = .skills(agent)
                    } label: {
                        Label(
                            t("aiAgentsSkills", en: "Skills", zh: "技能"),
                            systemImage: "sparkles"
                        )
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    if supportsHermesSessions(agent) {
                        Button {
                            activeSheet = .hermesSessions(agent)
                        } label: {
                            Label(
                                t("aiHermesSessionsTitle", en: "Hermes Sessions", zh: "聊天会话"),
                                systemImage: "text.bubble"
                            )
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Button(role: .destructive) {
                        pendingDelete = agent
                    } label: {
                        Label(t("commonDelete", en: "Delete", zh: "删除"), systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(store.isWorking)
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.vertical, SemanticColors.spacingXs / 2)
        .contextMenu {
            Button {
                activeSheet = .channels(agent)
            } label: {
                Label(
                    t("aiAgentChannelsTitle", en: "Agent Channels", zh: "智能体渠道"),
                    systemImage: "bubble.left.and.bubble.right"
                )
            }

            if supportsPlugins(agent) {
                Button {
                    activeSheet = .plugins(agent)
                } label: {
                    Label(
                        t("aiAgentPluginsTitle", en: "Plugins", zh: "智能体插件"),
                        systemImage: "puzzlepiece.extension"
                    )
                }
            }

            Button {
                activeSheet = .skills(agent)
            } label: {
                Label(
                    t("aiAgentsSkills", en: "Skills", zh: "技能"),
                    systemImage: "sparkles"
                )
            }

            if supportsHermesSessions(agent) {
                Button {
                    activeSheet = .hermesSessions(agent)
                } label: {
                    Label(
                        t("aiHermesSessionsTitle", en: "Hermes Sessions", zh: "聊天会话"),
                        systemImage: "text.bubble"
                    )
                }
            }

            Divider()

            Button(role: .destructive) {
                pendingDelete = agent
            } label: {
                Label(t("commonDelete", en: "Delete", zh: "删除"), systemImage: "trash")
            }
        }
        #if os(iOS)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                pendingDelete = agent
            } label: {
                Label(t("commonDelete", en: "Delete", zh: "删除"), systemImage: "trash")
            }
        }
        #endif
    }

    @ViewBuilder
    private func sheetDestination(_ sheet: ActiveSheet) -> some View {
        switch sheet {
        case .channels(let agent):
            AiAgentChannelsView(
                channel: channel,
                agentId: agent.id,
                agentName: agent.name,
                agentType: agent.agentType
            )
        case .plugins(let agent):
            AiAgentExtensionsView(
                channel: channel,
                agentId: agent.id,
                agentName: agent.name,
                agentType: agent.agentType,
                pluginsMode: true
            )
        case .skills(let agent):
            AiAgentExtensionsView(
                channel: channel,
                agentId: agent.id,
                agentName: agent.name,
                agentType: agent.agentType,
                pluginsMode: false
            )
        case .hermesSessions(let agent):
            AiHermesSessionsView(channel: channel, agentId: agent.id, agentName: agent.name)
        }
    }

    private func supportsPlugins(_ agent: NativeAiAgentSummary) -> Bool {
        agent.agentType.lowercased() == "openclaw"
    }

    private func supportsHermesSessions(_ agent: NativeAiAgentSummary) -> Bool {
        agent.agentType.lowercased().contains("hermes")
    }

    private func deleteAgent(_ agent: NativeAiAgentSummary) async {
        let ok = await store.deleteAgent(id: agent.id)
        if ok {
            $notice.showOperationNotice(
                t("commonDeleteSuccess", en: "Deleted", zh: "已删除")
            )
        }
    }
}
