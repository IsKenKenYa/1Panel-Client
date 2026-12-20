import SwiftUI

// MARK: - 安全网关视图

/// 安全网关中心：面板 TLS 状态、证书风险与配置回滚（双端复用）。
public struct SecurityGatewayView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: SecurityGatewayStore
    @State private var confirmRollback = false
    @State private var notice: String?

    public init(channel: any DataChannel) {
        _store = StateObject(wrappedValue: SecurityGatewayStore(channel: channel))
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        Group {
            if store.isLoading && store.state.certificates.isEmpty && store.state.risks.isEmpty && store.errorMessage == nil {
                LoadingView()
            } else if let errorMessage = store.errorMessage,
                      store.state.certificates.isEmpty && store.state.recentSnapshots.isEmpty {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await store.load() }
                }
            } else {
                List {
                    if let errorMessage = store.errorMessage {
                        Section {
                            HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                                Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                                    .font(.caption)
                                    .foregroundStyle(SemanticColors.danger)
                                Spacer()
                                Button(t("commonRetry", "Retry")) {
                                    Task { await store.load() }
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }

                    Section(t("securityGatewayOverviewTitle", "Gateway Status")) {
                        InfoLine(
                            label: t("panelSslTitle", "Panel TLS"),
                            value: store.errorMessage != nil
                                ? "--"
                                : (store.state.panelTlsEnabled
                                    ? t("systemSettingsEnabled", "Enabled")
                                    : t("systemSettingsDisabled", "Disabled"))
                        )
                        InfoLine(
                            label: t("openrestyPageTitle", "OpenResty"),
                            value: store.errorMessage != nil
                                ? "--"
                                : (store.state.openRestyRunning
                                    ? t("statusRunning", "Running")
                                    : t("statusStopped", "Stopped"))
                        )
                        InfoLine(
                            label: t("securityGatewayExpiringCerts", "Expiring Certificates"),
                            value: store.errorMessage != nil ? "--" : "\(store.state.expiringCertificateCount)"
                        )
                    }

                    if !store.state.certificates.isEmpty {
                        Section(t("securityGatewayCertsTitle", "Certificates")) {
                            ForEach(store.state.certificates) { cert in
                                HStack(spacing: SemanticColors.spacingSm) {
                                    VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                                        Text(cert.primaryDomain)
                                            .font(.subheadline.weight(.medium))
                                        if !cert.expireDate.isEmpty {
                                            Text(cert.expireDate)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    StatusBadge(
                                        text: cert.status,
                                        color: StatusPalette.serviceStatus(cert.status)
                                    )
                                }
                            }
                        }
                    }

                    if !store.state.risks.isEmpty {
                        Section(t("securityGatewayRisksTitle", "Risks")) {
                            ForEach(store.state.risks) { risk in
                                VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
                                    HStack {
                                        Text(localizedRiskTitle(risk.title)).font(.subheadline.weight(.medium))
                                        Spacer()
                                        StatusBadge(text: risk.level, color: StatusPalette.serviceStatus(risk.level))
                                    }
                                    Text(localizedRiskMessage(risk)).font(.caption).foregroundStyle(.secondary)
                                }
                                .padding(.vertical, SemanticColors.spacingXs / 2)
                            }
                        }
                    }

                    if !store.state.recentSnapshots.isEmpty {
                        Section(t("securityGatewaySnapshotsTitle", "Recent Snapshots")) {
                            ForEach(store.state.recentSnapshots) { snapshot in
                                VStack(alignment: .leading, spacing: SemanticColors.spacingXs) {
                                    Text(snapshot.title).font(.subheadline.weight(.medium))
                                    if !snapshot.summary.isEmpty {
                                        Text(snapshot.summary).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Text(snapshot.createdAt).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            Button(role: .destructive) {
                                confirmRollback = true
                            } label: {
                                if store.isRollingBack {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Label(t("securityGatewayRollbackAction", "Rollback Latest Snapshot"), systemImage: "arrow.uturn.backward")
                                }
                            }
                            .disabled(store.isRollingBack)
                            .accessibilityLabel(t("securityGatewayRollbackAction", "Rollback Latest Snapshot"))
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
        }
        .navigationTitle(t("securityGatewayTitle", "Security Gateway"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await store.load() }
                } label: {
                    Label(t("commonRefresh", "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
                .accessibilityLabel(t("commonRefresh", "Refresh"))
            }
        }
        .confirmationDialog(
            t("securityGatewayRollbackConfirm", "Rollback latest gateway configuration?"),
            isPresented: $confirmRollback,
            titleVisibility: .visible
        ) {
            Button(t("securityGatewayRollbackAction", "Rollback"), role: .destructive) {
                Task {
                    let ok = await store.rollbackLatest()
                    $notice.showOperationNotice(
                        ok
                            ? t("commonOperationSuccess", "Rolled back")
                            : t("commonOperationFailed", "Rollback failed")
                    )
                }
            }
            Button(t("commonCancel", "Cancel"), role: .cancel) {}
        }
        .operationNotice(notice)
        .task { await store.load() }
    }

    private func localizedRiskTitle(_ raw: String) -> String {
        switch raw {
        case "Panel TLS expired":
            return t("securityGatewayRiskPanelTlsExpiredTitle", raw)
        case "Website certificates expiring":
            return t("securityGatewayRiskWebsiteCertsExpiringTitle", raw)
        case "OpenResty status unavailable":
            return t("securityGatewayRiskOpenRestyUnavailableTitle", raw)
        default:
            return raw
        }
    }

    private func localizedRiskMessage(_ risk: SecurityRiskNotice) -> String {
        switch risk.title {
        case "Panel TLS expired":
            return t("securityGatewayRiskPanelTlsExpiredMessage", risk.message)
        case "OpenResty status unavailable":
            return t("securityGatewayRiskOpenRestyUnavailableMessage", risk.message)
        default:
            return risk.message
        }
    }
}

// MARK: - 主机诊断视图

/// 主机诊断：运行摘要、可选 Goroutine 快照开关与 Profile 采集（双端复用）。
public struct HostDiagnosticsView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: HostDiagnosticsStore
    @State private var includeGoroutines = false
    @State private var notice: String?

    public init(channel: any DataChannel) {
        _store = StateObject(wrappedValue: HostDiagnosticsStore(channel: channel))
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        Group {
            if store.isLoading && store.state.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.state.isEmpty {
                ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) {
                    Task { await store.load(includeGoroutines: includeGoroutines) }
                }
            } else {
                List {
                    Section(t("hostDiagnosticsOptionsTitle", "Options")) {
                        Toggle(t("hostDiagnosticsIncludeGoroutines", "Include Goroutine Snapshot"), isOn: $includeGoroutines)
                            .onChange(of: includeGoroutines) { value in
                                Task { await store.load(includeGoroutines: value) }
                            }
                            .accessibilityLabel(t("hostDiagnosticsIncludeGoroutines", "Include Goroutine Snapshot"))
                    }

                    Section(t("hostDiagnosticsSummaryTitle", "Diagnostics Summary")) {
                        if store.state.summaryEntries.isEmpty {
                            Text(t("hostDiagnosticsEmptySummary", "No diagnostic summary available."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(store.state.summaryEntries) { entry in
                                InfoLine(label: entry.key, value: entry.value)
                            }
                        }
                    }

                    Section(t("hostDiagnosticsProfileTitle", "Runtime Profile")) {
                        Button {
                            Task { await capture("cpu") }
                        } label: {
                            Label(t("hostDiagnosticsCaptureCpu", "Capture CPU Profile (10s)"), systemImage: "waveform.path.ecg")
                        }
                        .disabled(store.isCapturing)

                        Button {
                            Task { await capture("heap") }
                        } label: {
                            Label(t("hostDiagnosticsCaptureHeap", "Capture Heap Profile"), systemImage: "memorychip")
                        }
                        .disabled(store.isCapturing)
                    }

                    if includeGoroutines {
                        Section(t("hostDiagnosticsGoroutinesTitle", "Goroutines")) {
                            if store.state.goroutinesText.isEmpty {
                                Text(t("hostDiagnosticsNoGoroutines", "No goroutine snapshot returned."))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(store.state.goroutinesText)
                                    .font(.caption.monospaced())
                                    .textSelection(.enabled)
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
                .refreshable { await store.load(includeGoroutines: includeGoroutines) }
                #elseif os(macOS)
                .listStyle(.inset)
                #endif
            }
        }
        .navigationTitle(t("hostDiagnosticsTitle", "Host Diagnostics"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await store.load(includeGoroutines: includeGoroutines) }
                } label: {
                    Label(t("commonRefresh", "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
                .accessibilityLabel(t("commonRefresh", "Refresh"))
            }
        }
        .operationNotice(notice)
        .task { await store.load(includeGoroutines: includeGoroutines) }
    }

    private func capture(_ type: String) async {
        if await store.captureProfile(type: type) {
            $notice.showOperationNotice(t("commonOperationSuccess", "Profile capture started"))
        }
    }
}

// MARK: - 命令库与脚本库视图

/// 命令库与脚本库聚合视图（双端复用）：支持命令增改删、脚本列表同步与删除。
public struct CommandsAndScriptsView: View {
    public enum Tab: String, CaseIterable, Identifiable, Sendable {
        case commands
        case scripts

        public var id: String { rawValue }
    }

    @Environment(\.translationsProvider) private var translations
    @StateObject private var commandsStore: CommandsStore
    @StateObject private var scriptsStore: ScriptLibraryStore
    @State private var selectedTab: Tab
    @State private var showCommandSheet = false
    @State private var editingCommand: CommandRow?
    @State private var commandName = ""
    @State private var commandContent = ""
    @State private var commandGroupId = 0
    @State private var pendingDeleteCommand: CommandRow?
    @State private var pendingDeleteScript: ScriptRow?
    @State private var notice: String?

    public init(channel: any DataChannel, initialTab: Tab = .commands) {
        _commandsStore = StateObject(wrappedValue: CommandsStore(channel: channel))
        _scriptsStore = StateObject(wrappedValue: ScriptLibraryStore(channel: channel))
        _selectedTab = State(initialValue: initialTab)
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        VStack(spacing: 0) {
            Picker(t("commandsAndScriptsTitle", "Commands & Scripts"), selection: $selectedTab) {
                Text(t("serverModuleCommand", "Commands")).tag(Tab.commands)
                Text(t("serverModuleScriptLibrary", "Script Library")).tag(Tab.scripts)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, SemanticColors.spacingLg)
            .padding(.vertical, SemanticColors.spacingSm)

            if selectedTab == .commands {
                commandsContent
            } else {
                scriptsContent
            }
        }
        .navigationTitle(
            selectedTab == .commands
                ? t("serverModuleCommand", "Commands")
                : t("serverModuleScriptLibrary", "Script Library")
        )
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                if selectedTab == .commands {
                    Button {
                        editingCommand = nil
                        commandName = ""
                        commandContent = ""
                        commandGroupId = commandsStore.groups.first?.groupId ?? 0
                        showCommandSheet = true
                    } label: {
                        Label(t("commonCreate", "Add"), systemImage: "plus")
                    }
                    .accessibilityLabel(t("commandCreateTitle", "New Command"))
                } else {
                    Button {
                        Task {
                            let ok = await scriptsStore.syncScripts(failureFallback: t("commonOperationFailed", "Sync failed"))
                            if ok {
                                $notice.showOperationNotice(t("commonOperationSuccess", "Synced"))
                            }
                        }
                    } label: {
                        if scriptsStore.isSyncing {
                            ProgressView().controlSize(.small)
                        } else {
                            Label(t("commonSync", "Sync"), systemImage: "arrow.triangle.2.circlepath")
                        }
                    }
                    .disabled(scriptsStore.isSyncing)
                    .accessibilityLabel(t("commonSync", "Sync"))
                }

                Button {
                    Task {
                        if selectedTab == .commands {
                            await commandsStore.load()
                        } else {
                            await scriptsStore.load()
                        }
                    }
                } label: {
                    Label(t("commonRefresh", "Refresh"), systemImage: "arrow.clockwise")
                }
                .accessibilityLabel(t("commonRefresh", "Refresh"))
            }
        }
        .sheet(isPresented: $showCommandSheet) {
            commandEditorSheet
        }
        .confirmationDialog(
            t("commonDeleteConfirm", "Delete this command?"),
            isPresented: Binding(get: { pendingDeleteCommand != nil }, set: { if !$0 { pendingDeleteCommand = nil } }),
            titleVisibility: .visible
        ) {
            if let item = pendingDeleteCommand {
                Button(t("commonDelete", "Delete"), role: .destructive) {
                    pendingDeleteCommand = nil
                    Task {
                        let ok = await commandsStore.deleteCommand(id: item.commandId, failureFallback: t("commonDeleteFailed", "Delete failed"))
                        if ok { $notice.showOperationNotice(t("commonDeleteSuccess", "Deleted")) }
                    }
                }
            }
            Button(t("commonCancel", "Cancel"), role: .cancel) { pendingDeleteCommand = nil }
        }
        .confirmationDialog(
            t("commonDeleteConfirm", "Delete this script?"),
            isPresented: Binding(get: { pendingDeleteScript != nil }, set: { if !$0 { pendingDeleteScript = nil } }),
            titleVisibility: .visible
        ) {
            if let script = pendingDeleteScript {
                Button(t("commonDelete", "Delete"), role: .destructive) {
                    pendingDeleteScript = nil
                    Task {
                        let ok = await scriptsStore.deleteScript(id: script.scriptId, failureFallback: t("commonDeleteFailed", "Delete failed"))
                        if ok { $notice.showOperationNotice(t("commonDeleteSuccess", "Deleted")) }
                    }
                }
            }
            Button(t("commonCancel", "Cancel"), role: .cancel) { pendingDeleteScript = nil }
        }
        .operationNotice(notice)
        .task {
            await commandsStore.load()
            await scriptsStore.load()
        }
    }

    @ViewBuilder
    private var commandsContent: some View {
        if commandsStore.isLoading && commandsStore.commands.isEmpty {
            LoadingView()
        } else if let errorMessage = commandsStore.errorMessage, commandsStore.commands.isEmpty {
            ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) { Task { await commandsStore.load() } }
        } else if commandsStore.commands.isEmpty {
            EmptyStateView(icon: "text.badge.plus", message: t("commandEmptyTitle", "No commands"))
        } else {
            List {
                if let errorMessage = commandsStore.errorMessage {
                    Section {
                        HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                            Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                                .font(.caption)
                                .foregroundStyle(SemanticColors.danger)
                            Spacer()
                            Button(t("commonRetry", "Retry")) {
                                Task { await commandsStore.load() }
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
                ForEach(commandsStore.commands) { item in
                    HStack(spacing: SemanticColors.spacingMd) {
                        VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                            HStack(spacing: SemanticColors.spacingSm) {
                                Text(item.name).font(.subheadline.weight(.medium))
                                if !item.groupBelong.isEmpty {
                                    StatusBadge(text: item.groupBelong, color: SemanticColors.info)
                                }
                            }
                            Text(item.command)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                        Spacer()
                        Button {
                            editingCommand = item
                            commandName = item.name
                            commandContent = item.command
                            commandGroupId = item.groupId
                            showCommandSheet = true
                        } label: {
                            Image(systemName: "pencil")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(t("commonEdit", "Edit"))

                        Button(role: .destructive) {
                            pendingDeleteCommand = item
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(t("commonDelete", "Delete"))
                    }
                    .padding(.vertical, SemanticColors.spacingXs / 2)
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            .refreshable { await commandsStore.load() }
            #elseif os(macOS)
            .listStyle(.inset)
            #endif
        }
    }

    @ViewBuilder
    private var scriptsContent: some View {
        if scriptsStore.isLoading && scriptsStore.scripts.isEmpty {
            LoadingView()
        } else if let errorMessage = scriptsStore.errorMessage, scriptsStore.scripts.isEmpty {
            ErrorView(message: AppleBilingualStrings.localizeError(errorMessage, using: translations)) { Task { await scriptsStore.load() } }
        } else if scriptsStore.scripts.isEmpty {
            EmptyStateView(icon: "scroll", message: t("scriptLibraryEmptyTitle", "No scripts"))
        } else {
            List {
                if let errorMessage = scriptsStore.errorMessage {
                    Section {
                        HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                            Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                                .font(.caption)
                                .foregroundStyle(SemanticColors.danger)
                            Spacer()
                            Button(t("commonRetry", "Retry")) {
                                Task { await scriptsStore.load() }
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
                ForEach(scriptsStore.scripts) { script in
                    HStack(spacing: SemanticColors.spacingMd) {
                        VStack(alignment: .leading, spacing: SemanticColors.spacingXs / 2) {
                            HStack(spacing: SemanticColors.spacingSm) {
                                Text(script.label.isEmpty ? script.name : script.label)
                                    .font(.subheadline.weight(.medium))
                                if script.isSystem {
                                    StatusBadge(text: t("commonSystem", "System"), color: SemanticColors.info)
                                }
                            }
                            if !script.description.isEmpty {
                                Text(script.description).font(.caption).foregroundStyle(.secondary)
                            }
                            if !script.groupBelong.isEmpty {
                                Text(script.groupBelong).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if !script.isSystem {
                            Button(role: .destructive) {
                                pendingDeleteScript = script
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(t("commonDelete", "Delete"))
                        }
                    }
                    .padding(.vertical, SemanticColors.spacingXs / 2)
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            .refreshable { await scriptsStore.load() }
            #elseif os(macOS)
            .listStyle(.inset)
            #endif
        }
    }

    private var commandEditorSheet: some View {
        NavigationStack {
            Form {
                TextField(t("commonName", "Name"), text: $commandName)
                TextField(t("commandContentLabel", "Command"), text: $commandContent, axis: .vertical)
                    .font(.caption.monospaced())
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif
                if !commandsStore.groups.isEmpty {
                    Picker(t("commonGroup", "Group"), selection: $commandGroupId) {
                        ForEach(commandsStore.groups) { group in
                            Text(group.name).tag(group.groupId)
                        }
                    }
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            .frame(minWidth: 420, minHeight: 260)
            #endif
            .navigationTitle(
                editingCommand == nil
                    ? t("commandCreateTitle", "New Command")
                    : t("commandEditTitle", "Edit Command")
            )
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t("commonCancel", "Cancel")) { showCommandSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t("commonSave", "Save")) {
                        Task {
                            let ok = await commandsStore.saveCommand(
                                id: editingCommand?.commandId,
                                name: commandName,
                                command: commandContent,
                                groupId: commandGroupId,
                                failureFallback: t("commonSaveFailed", "Save failed")
                            )
                            if ok {
                                showCommandSheet = false
                                $notice.showOperationNotice(t("commonSaveSuccess", "Saved"))
                            }
                        }
                    }
                    .disabled(commandName.trimmingCharacters(in: .whitespaces).isEmpty || commandContent.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - 应用锁与 MFA 状态视图

/// 应用锁策略与面板 MFA 状态聚合视图（双端复用）。
public struct AppLockAndMfaView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: AppLockAndMfaStore
    private let serverId: String?
    private let relockOptions = [0, 1, 5, 15, 30]
    private let knownModules: [(id: String, titleKey: String, fallback: String)] = [
        ("servers", "navServer", "Servers"),
        ("files", "navFiles", "Files"),
        ("containers", "serverModuleContainers", "Containers"),
        ("websites", "serverModuleWebsites", "Websites"),
        ("databases", "serverModuleDatabases", "Databases"),
        ("security", "navSecurity", "Security"),
        ("terminal", "serverModuleTerminal", "Terminal"),
        ("ssh", "serverModuleSsh", "SSH Service"),
    ]

    public init(channel: any DataChannel, serverId: String? = nil) {
        _store = StateObject(wrappedValue: AppLockAndMfaStore(channel: channel))
        self.serverId = serverId
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        Form {
            Section(t("appLockTitle", "App Lock")) {
                Toggle(
                    t("appLockEnable", "Enable App Lock"),
                    isOn: Binding(
                        get: { store.lockState.enabled },
                        set: { value in
                            Task {
                                _ = await store.updateLockSettings([
                                    "enabled": value,
                                    "reason": t("appLockUnlockReasonEnable", "Verify your identity to update App Lock"),
                                    "failureMessage": t("appLockAuthFailed", "Authentication failed"),
                                ])
                            }
                        }
                    )
                )
                .disabled(!store.lockState.supported || store.isUpdating)

                InfoLine(
                    label: t("appLockStatusLabel", "Session"),
                    value: store.lockState.unlocked
                        ? t("appLockUnlocked", "Unlocked")
                        : t("appLockLocked", "Locked")
                )

                if !store.lockState.supported && !store.lockState.reason.isEmpty {
                    Text(store.lockState.reason)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if store.lockState.enabled {
                Section(t("appLockBehaviorTitle", "Lock Policy")) {
                    Toggle(
                        t("appLockLockOnOpen", "Lock on app open"),
                        isOn: Binding(
                            get: { store.lockState.lockOnAppOpen },
                            set: { value in Task { _ = await store.updateLockSettings(["lockOnAppOpen": value]) } }
                        )
                    )
                    Toggle(
                        t("appLockLockOnProtectedModule", "Lock protected modules"),
                        isOn: Binding(
                            get: { store.lockState.lockOnProtectedModule },
                            set: { value in Task { _ = await store.updateLockSettings(["lockOnProtectedModule": value]) } }
                        )
                    )
                    Picker(
                        t("appLockRelockTimeout", "Auto-lock delay"),
                        selection: Binding(
                            get: { store.lockState.relockAfterMinutes },
                            set: { value in Task { _ = await store.updateLockSettings(["relockAfterMinutes": value]) } }
                        )
                    ) {
                        ForEach(relockOptions, id: \.self) { minutes in
                            Text(minutes == 0 ? t("appLockImmediately", "Immediately") : "\(minutes) \(t("commonMinutesShort", "min"))").tag(minutes)
                        }
                    }
                }

                Section(t("appLockProtectedModulesTitle", "Protected Modules")) {
                    ForEach(knownModules, id: \.id) { module in
                        Toggle(
                            t(module.titleKey, module.fallback),
                            isOn: Binding(
                                get: { store.lockState.protectedModuleIds.contains(module.id) },
                                set: { isOn in
                                    var next = store.lockState.protectedModuleIds
                                    if isOn { next.insert(module.id) } else { next.remove(module.id) }
                                    Task { _ = await store.updateLockSettings(["protectedModuleIds": Array(next).sorted()]) }
                                }
                            )
                        )
                    }
                }
            }

            Section(t("securityMfaTitle", "Panel MFA Status")) {
                let mfaHasError = !store.mfaStatus.error.isEmpty || (!store.mfaStatus.success && store.errorMessage != nil)
                let mfaLoaded = store.mfaStatus.success && store.mfaStatus.error.isEmpty
                if store.isLoading && !mfaLoaded && !mfaHasError {
                    ProgressView().controlSize(.small)
                } else if mfaHasError {
                    let message = !store.mfaStatus.error.isEmpty
                        ? store.mfaStatus.error
                        : (store.errorMessage ?? t("commonLoadFailedTitle", "Failed to load"))
                    InfoLine(label: t("securityMfaEnabledLabel", "MFA Enabled"), value: "--")
                    InfoLine(label: t("securityMfaSessionRequired", "Requires Session Login"), value: "--")
                    HStack(alignment: .top, spacing: SemanticColors.spacingSm) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(SemanticColors.warning)
                            .accessibilityHidden(true)
                        Text(AppleBilingualStrings.localizeError(message, using: translations))
                            .font(.caption)
                            .foregroundStyle(SemanticColors.warning)
                    }
                    .padding(.vertical, SemanticColors.spacingXs / 2)
                } else if !mfaLoaded {
                    InfoLine(label: t("securityMfaEnabledLabel", "MFA Enabled"), value: "--")
                    InfoLine(label: t("securityMfaSessionRequired", "Requires Session Login"), value: "--")
                } else {
                    InfoLine(
                        label: t("securityMfaEnabledLabel", "MFA Enabled"),
                        value: store.mfaStatus.mfaEnabled
                            ? t("systemSettingsEnabled", "Enabled")
                            : t("systemSettingsDisabled", "Disabled")
                    )
                    InfoLine(
                        label: t("securityMfaSessionRequired", "Requires Session Login"),
                        value: store.mfaStatus.requiresSessionLogin
                            ? t("commonYes", "Yes")
                            : t("commonNo", "No")
                    )
                    if !store.mfaStatus.userName.isEmpty {
                        InfoLine(label: t("commonUsername", "User"), value: store.mfaStatus.userName)
                    }
                    if store.mfaStatus.mfaInterval > 0 {
                        InfoLine(
                            label: t("securityMfaInterval", "Code Interval"),
                            value: "\(store.mfaStatus.mfaInterval)s"
                        )
                    }
                }
                Button {
                    Task { await store.refreshMfaStatus(serverId: serverId) }
                } label: {
                    Label(
                        mfaHasError
                            ? t("commonRetry", "Retry")
                            : t("securityMfaRefreshAction", "Refresh MFA Status"),
                        systemImage: "arrow.clockwise"
                    )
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
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(t("appLockAndMfaTitle", "App Lock & MFA"))
        .task { await store.load(serverId: serverId) }
    }
}

// MARK: - 应用更新检查视图

/// 应用更新检查页（双端复用）：调用 `checkAppUpdate` 展示最新版本、更新说明与发布链接。
public struct AppUpdateCheckView: View {
    @Environment(\.translationsProvider) private var translations
    @Environment(\.openURL) private var openURL
    @StateObject private var store: AppUpdateCheckStore

    public init(channel: any DataChannel) {
        _store = StateObject(wrappedValue: AppUpdateCheckStore(channel: channel))
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        Form {
            Section(t("appUpdateStatusTitle", "Version Status")) {
                if store.isChecking {
                    HStack(spacing: SemanticColors.spacingSm) {
                        ProgressView().controlSize(.small)
                        Text(t("appUpdateChecking", "Checking for updates..."))
                            .foregroundStyle(.secondary)
                    }
                } else if let state = store.state {
                    InfoLine(
                        label: t("appUpdateCurrentVersion", "Current Version"),
                        value: state.currentVersion.isEmpty ? "--" : state.currentVersion
                    )
                    InfoLine(
                        label: t("appUpdateLatestVersion", "Latest Version"),
                        value: state.latestVersion.isEmpty ? "--" : state.latestVersion
                    )
                    InfoLine(
                        label: t("commonStatus", "Status"),
                        value: state.updateAvailable
                            ? t("appUpdateAvailableShort", "Update Available")
                            : t("appUpdateUpToDate", "You are up to date")
                    )
                    if state.updateAvailable, let url = URL(string: state.releaseUrl), !state.releaseUrl.isEmpty {
                        Button {
                            openURL(url)
                        } label: {
                            Label(t("appUpdateOpenRelease", "Open Release Page"), systemImage: "arrow.up.right.square")
                        }
                    }
                } else {
                    Text(t("appUpdateIdleHint", "Tap Check Now to query the latest release."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Button {
                    Task { await store.check() }
                } label: {
                    Label(t("appUpdateCheck", "Check for updates"), systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(store.isChecking)
                .accessibilityLabel(t("appUpdateCheck", "Check for updates"))
            }

            if let notes = store.state?.releaseNotes, !notes.isEmpty {
                Section(t("appUpdateReleaseNotes", "Release Notes")) {
                    Text(notes)
                        .font(.caption)
                        .textSelection(.enabled)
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
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(t("appUpdateCheck", "Check for updates"))
        .task { await store.check() }
    }
}

// MARK: - API 连通性探测视图

/// 面板 API 连通性探测工具（双端复用）：调用 `probePanelApi` 检测当前或自定义面板。
public struct ApiProbeView: View {
    @Environment(\.translationsProvider) private var translations
    @StateObject private var store: ApiProbeStore
    @State private var serverId: String
    @State private var url = ""
    @State private var apiKey = ""
    @State private var panelType = "1panel"
    @State private var allowInsecureTls = false

    public init(channel: any DataChannel, defaultServerId: String = "") {
        _store = StateObject(wrappedValue: ApiProbeStore(channel: channel))
        _serverId = State(initialValue: defaultServerId)
    }

    private func t(_ key: String, _ fallback: String) -> String {
        AppleBilingualStrings.resolve(key, fallback: fallback, using: translations)
    }

    public var body: some View {
        Form {
            Section(t("apiProbeTargetTitle", "Probe Target")) {
                TextField(t("apiProbeServerIdLabel", "Server ID (optional)"), text: $serverId)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif
                TextField(t("serverUrlLabel", "Panel URL (optional)"), text: $url)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    #endif
                SecureField(t("serverApiKeyLabel", "API Key (optional)"), text: $apiKey)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    #endif
                Picker(t("apiProbePanelType", "Panel Type"), selection: $panelType) {
                    Text("1Panel V2").tag("1panel")
                    Text("1Panel V1").tag("1panel_v1")
                }
                Toggle(t("apiProbeAllowInsecureTls", "Allow self-signed TLS"), isOn: $allowInsecureTls)
            }

            Section {
                Button {
                    Task {
                        await store.probe(
                            serverId: serverId,
                            url: url,
                            apiKey: apiKey,
                            panelType: panelType,
                            allowInsecureTls: allowInsecureTls
                        )
                    }
                } label: {
                    if store.isProbing {
                        HStack(spacing: SemanticColors.spacingSm) {
                            ProgressView().controlSize(.small)
                            Text(t("apiProbeRunning", "Probing..."))
                        }
                    } else {
                        Label(t("apiProbeAction", "Run API Probe"), systemImage: "antenna.radiowaves.left.and.right")
                    }
                }
                .disabled(store.isProbing)
                .accessibilityLabel(t("apiProbeAction", "Run API Probe"))
            }

            if let result = store.result {
                Section(t("apiProbeResultTitle", "Result")) {
                    HStack {
                        Text(t("commonStatus", "Status"))
                            .foregroundStyle(.secondary)
                        Spacer()
                        StatusBadge(
                            text: result.success
                                ? t("apiProbeSuccess", "Reachable")
                                : t("apiProbeFailed", "Failed"),
                            color: result.success ? SemanticColors.success : SemanticColors.danger
                        )
                    }
                    InfoLine(
                        label: t("apiProbeLatency", "Response Time"),
                        value: "\(result.responseTimeMs) ms"
                    )
                    if !result.operatingSystem.isEmpty {
                        InfoLine(
                            label: t("dashboardOsLabel", "OS"),
                            value: result.operatingSystem
                        )
                    }
                    if !result.error.isEmpty {
                        Text(AppleBilingualStrings.localizeError(result.error, using: translations))
                            .font(.caption)
                            .foregroundStyle(SemanticColors.danger)
                            .textSelection(.enabled)
                    }
                }
            } else if let errorMessage = store.errorMessage {
                Section {
                    Text(AppleBilingualStrings.localizeError(errorMessage, using: translations))
                        .font(.caption)
                        .foregroundStyle(SemanticColors.danger)
                }
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(t("apiProbeTitle", "API Probe"))
    }
}
