import AppleSharedUI
import SwiftUI

/// 命令库：查询、创建与删除快捷命令。
struct CommandsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = CommandsStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var showCreateSheet = false
    @State private var name = ""
    @State private var commandText = ""
    @State private var groupId = 0
    @State private var pendingDelete: CommandRow?
    @State private var notice: String?

    var body: some View {
        Group {
            if store.isLoading && store.commands.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.commands.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.commands.isEmpty {
                EmptyStateView(
                    icon: "text.badge.plus",
                    message: translations.get("commandEmptyTitle", fallback: "No commands")
                )
            } else {
                List {
                    Section(translations.get("serverModuleCommand", fallback: "Commands")) {
                        ForEach(store.commands) { item in
                            VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                HStack {
                                    Text(item.name)
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    if !item.groupBelong.isEmpty {
                                        StatusBadge(text: item.groupBelong, color: DesignTokens.moduleTerminal)
                                    }
                                }
                                Text(item.command)
                                    .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    pendingDelete = item
                                } label: {
                                    Label(translations.get("commonDelete", fallback: "Delete"), systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable { await store.load() }
            }
        }
        .navigationTitle(translations.get("serverModuleCommand", fallback: "Commands"))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    name = ""
                    commandText = ""
                    groupId = store.groups.first?.groupId ?? 0
                    showCreateSheet = true
                } label: {
                    Label(translations.get("commonCreate", fallback: "Add"), systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            NavigationStack {
                Form {
                    TextField(translations.get("commonName", fallback: "Name"), text: $name)
                    TextField(translations.get("commandContentLabel", fallback: "Command"), text: $commandText, axis: .vertical)
                        .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if !store.groups.isEmpty {
                        Picker(translations.get("commonGroup", fallback: "Group"), selection: $groupId) {
                            ForEach(store.groups) { group in
                                Text(group.name).tag(group.groupId)
                            }
                        }
                    }
                }
                .navigationTitle(translations.get("commandCreateTitle", fallback: "New Command"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(translations.get("commonCancel", fallback: "Cancel")) { showCreateSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(translations.get("commonSave", fallback: "Save")) {
                            Task {
                                let ok = await store.createCommand(
                                    name: name,
                                    command: commandText,
                                    groupId: groupId,
                                    failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")
                                )
                                if ok {
                                    showCreateSheet = false
                                    $notice.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
                                }
                            }
                        }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || commandText.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
        }
        .confirmationDialog(
            translations.get("commonDeleteConfirm", fallback: "Delete this command?"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let item = pendingDelete {
                Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                    pendingDelete = nil
                    Task {
                        _ = await store.deleteCommand(
                            id: item.commandId,
                            failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")
                        )
                    }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDelete = nil }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}

/// 脚本库：脚本列表、同步与批量删除。
struct ScriptLibraryView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = ScriptLibraryStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var pendingDelete: ScriptRow?
    @State private var notice: String?

    var body: some View {
        Group {
            if store.isLoading && store.scripts.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.scripts.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.scripts.isEmpty {
                EmptyStateView(
                    icon: "scroll",
                    message: translations.get("scriptLibraryEmptyTitle", fallback: "No scripts")
                )
            } else {
                List {
                    Section(translations.get("serverModuleScriptLibrary", fallback: "Script Library")) {
                        ForEach(store.scripts) { script in
                            VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                HStack(spacing: DesignTokens.spacingSm) {
                                    Text(script.label.isEmpty ? script.name : script.label)
                                        .font(.subheadline.weight(.medium))
                                    if script.isSystem {
                                        StatusBadge(text: translations.get("commonSystem", fallback: "System"), color: DesignTokens.semanticInfo)
                                    }
                                    Spacer()
                                }
                                if !script.description.isEmpty {
                                    Text(script.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                if !script.groupBelong.isEmpty {
                                    Text(script.groupBelong)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                if !script.isSystem {
                                    Button(role: .destructive) {
                                        pendingDelete = script
                                    } label: {
                                        Label(translations.get("commonDelete", fallback: "Delete"), systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable { await store.load() }
            }
        }
        .navigationTitle(translations.get("serverModuleScriptLibrary", fallback: "Script Library"))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task {
                        let ok = await store.syncScripts(
                            failureFallback: translations.get("commonOperationFailed", fallback: "Sync failed")
                        )
                        if ok {
                            $notice.showOperationNotice(translations.get("commonOperationSuccess", fallback: "Synced"))
                        }
                    }
                } label: {
                    if store.isSyncing {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(translations.get("commonSync", fallback: "Sync"), systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .disabled(store.isSyncing)
            }
        }
        .confirmationDialog(
            translations.get("commonDeleteConfirm", fallback: "Delete this script?"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let script = pendingDelete {
                Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                    pendingDelete = nil
                    Task {
                        _ = await store.deleteScripts(
                            ids: [script.scriptId],
                            failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")
                        )
                    }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDelete = nil }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}

/// 主机诊断：运行摘要、Goroutine 快照与 Profile 采集。
struct HostDiagnosticsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = HostDiagnosticsStore(channel: IOSDataChannel(channelManager: .shared))
    @State private var notice: String?

    var body: some View {
        Group {
            if store.isLoading && store.state.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.state.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else {
                List {
                    Section(translations.get("hostDiagnosticsSummaryTitle", fallback: "Diagnostics Summary")) {
                        ForEach(store.state.summaryEntries) { entry in
                            InfoLine(label: entry.key, value: entry.value)
                        }
                    }
                    Section(translations.get("hostDiagnosticsProfileTitle", fallback: "Runtime Profile")) {
                        Button {
                            Task { await capture("cpu") }
                        } label: {
                            Label(translations.get("hostDiagnosticsCaptureCpu", fallback: "Capture CPU Profile (10s)"), systemImage: "waveform.path.ecg")
                        }
                        .disabled(store.isCapturing)
                        Button {
                            Task { await capture("heap") }
                        } label: {
                            Label(translations.get("hostDiagnosticsCaptureHeap", fallback: "Capture Heap Profile"), systemImage: "memorychip")
                        }
                        .disabled(store.isCapturing)
                    }
                    if !store.state.goroutinesText.isEmpty {
                        Section(translations.get("hostDiagnosticsGoroutinesTitle", fallback: "Goroutines")) {
                            Text(store.state.goroutinesText)
                                .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable { await store.load() }
            }
        }
        .navigationTitle(translations.get("hostDiagnosticsTitle", fallback: "Host Diagnostics"))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }

    private func capture(_ type: String) async {
        let ok = await store.captureProfile(type: type)
        if ok {
            $notice.showOperationNotice(translations.get("commonOperationSuccess", fallback: "Profile capture started"))
        }
    }
}

/// 独立主机 / SSH 终端视图。
struct HostTerminalView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = HostTerminalSessionStore(channel: IOSDataChannel(channelManager: .shared))
    let hostId: Int?
    @State private var commandInput = ""

    init(hostId: Int? = nil) {
        self.hostId = hostId
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: DesignTokens.spacingSm) {
                StatusBadge(text: store.status, color: StatusPalette.serviceStatus(store.status))
                Spacer()
                Button {
                    store.clearOutput()
                } label: {
                    Label(translations.get("containerActionCleanLog", fallback: "Clear"), systemImage: "trash")
                        .labelStyle(.iconOnly)
                }
                .disabled(store.output.isEmpty)
                if store.sessionId != nil {
                    Button {
                        Task { await store.close() }
                    } label: {
                        Label(translations.get("containerTerminalDisconnect", fallback: "Disconnect"), systemImage: "xmark.circle")
                            .labelStyle(.iconOnly)
                    }
                } else {
                    Button {
                        Task { await store.connect(hostId: hostId) }
                    } label: {
                        Label(translations.get("containerTerminalConnect", fallback: "Connect"), systemImage: "bolt.horizontal.circle")
                            .labelStyle(.iconOnly)
                    }
                }
            }
            .padding(.horizontal, DesignTokens.spacingLg)
            .padding(.vertical, DesignTokens.spacingSm)

            ScrollViewReader { proxy in
                ScrollView {
                    Group {
                        if store.isConnecting && store.output.isEmpty {
                            ProgressView().padding(.top, DesignTokens.spacingXl)
                        } else if let error = store.errorMessage, store.output.isEmpty {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(DesignTokens.semanticDanger)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(DesignTokens.spacingLg)
                        } else {
                            Text(store.output.isEmpty ? translations.get("terminalWorkbenchOpenHint", fallback: "Open or create a terminal session") : store.output)
                                .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                .foregroundStyle(store.output.isEmpty ? .secondary : .primary)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(DesignTokens.spacingMd)
                                .id("host-terminal-end")
                        }
                    }
                }
                .onChange(of: store.output) { _ in
                    proxy.scrollTo("host-terminal-end", anchor: .bottom)
                }
            }
            .background(SemanticColors.surface)

            HStack(spacing: DesignTokens.spacingSm) {
                TextField(translations.get("terminalWorkbenchCommand", fallback: "Command"), text: $commandInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                    .onSubmit { submit() }
                    .disabled(store.sessionId == nil)
                Button { submit() } label: {
                    Image(systemName: "arrow.up.circle.fill").font(.title2)
                }
                .disabled(store.sessionId == nil || commandInput.isEmpty)
                .accessibilityLabel(translations.get("commonSend", fallback: "Send"))
            }
            .padding(.horizontal, DesignTokens.spacingLg)
            .padding(.vertical, DesignTokens.spacingSm)
            .background(.bar)
        }
        .navigationTitle(translations.get("serverModuleTerminal", fallback: "Terminal"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.connect(hostId: hostId) }
        .onDisappear { Task { await store.close() } }
    }

    private func submit() {
        let line = commandInput + "\r"
        commandInput = ""
        Task { await store.send(line) }
    }
}
