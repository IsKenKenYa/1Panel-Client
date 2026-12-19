import AppleSharedUI
import SwiftUI

/// 命令库：直接复用共享 `AppleSharedUI.CommandsAndScriptsView`。
struct CommandsView: View {
    var body: some View {
        AppleSharedUI.CommandsAndScriptsView(
            channel: IOSDataChannel(channelManager: .shared),
            initialTab: .commands
        )
    }
}

/// 脚本库：直接复用共享 `AppleSharedUI.CommandsAndScriptsView`。
struct ScriptLibraryView: View {
    var body: some View {
        AppleSharedUI.CommandsAndScriptsView(
            channel: IOSDataChannel(channelManager: .shared),
            initialTab: .scripts
        )
    }
}

/// 主机诊断：直接复用共享 `AppleSharedUI.HostDiagnosticsView`。
struct HostDiagnosticsView: View {
    var body: some View {
        AppleSharedUI.HostDiagnosticsView(channel: IOSDataChannel(channelManager: .shared))
    }
}

/// 运维中心聚合页：集中提供网关、主机诊断、运行环境、工具箱、进程、SSH、脚本与命令库入口。
struct OperationsCenterView: View {
    @EnvironmentObject private var translations: TranslationsManager

    private let systemRoutes: [ModuleRoute] = [
        .openresty,
        .securityGateway,
        .hostDiagnostics,
        .hostNetwork,
        .hostTerminal,
        .processes,
        .ssh,
        .runtime,
        .toolbox,
        .disk,
    ]

    private let assetAndAutomationRoutes: [ModuleRoute] = [
        .hostAssets,
        .group,
        .commands,
        .scripts,
    ]

    var body: some View {
        List {
            Section(translations.get("operationsCenterSystemSectionTitle", fallback: "System & Runtime")) {
                ForEach(systemRoutes) { route in
                    NavigationLink(value: ServerRoute.module(route)) {
                        Label(route.title(translations), systemImage: route.icon)
                    }
                }
            }

            Section(translations.get("operationsCenterAutomationSectionTitle", fallback: "Assets & Automation")) {
                ForEach(assetAndAutomationRoutes) { route in
                    NavigationLink(value: ServerRoute.module(route)) {
                        Label(route.title(translations), systemImage: route.icon)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(translations.get("operationsCenterTitle", fallback: "Operations Center"))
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
