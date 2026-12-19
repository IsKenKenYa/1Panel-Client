import AppleSharedUI
import SwiftUI

// MARK: - 运行环境

struct RuntimesView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = RuntimesStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var pending: RuntimeOperation?

    var body: some View {
        Group {
            if store.isLoading && store.runtimes.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.runtimes.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.runtimes.isEmpty {
                EmptyStateView(
                    icon: "shippingbox",
                    message: translations.get("runtimeEmptyTitle", fallback: "No runtimes"),
                    description: translations.get("runtimeEmptyDescription", fallback: "Create a runtime from the panel to manage it here.")
                )
            } else {
                List {
                    Section(translations.get("operationsCenterRuntimeSectionTitle", fallback: "Runtime")) {
                        ForEach(store.runtimes) { runtime in
                            HStack(spacing: DesignTokens.spacingMd) {
                                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                    HStack(spacing: DesignTokens.spacingSm) {
                                        Text(runtime.name.isEmpty ? runtime.type : runtime.name)
                                            .font(.subheadline.weight(.medium))
                                        StatusBadge(text: runtime.status, color: StatusPalette.serviceStatus(runtime.status))
                                    }
                                    Text("\(runtime.type) · \(runtime.version)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if !runtime.port.isEmpty {
                                        Text("\(translations.get("sshPortLabel", fallback: "Port")) \(runtime.port)")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Button { pending = RuntimeOperation(runtime: runtime, operation: "start") } label: {
                                    Image(systemName: "play.circle")
                                }
                                .buttonStyle(.borderless)
                                .disabled(runtime.isRunning)
                                .accessibilityLabel(translations.get("runtimeActionStart", fallback: "Start"))
                                .help(translations.get("runtimeActionStart", fallback: "Start"))
                                Button { pending = RuntimeOperation(runtime: runtime, operation: "stop") } label: {
                                    Image(systemName: "stop.circle")
                                }
                                .buttonStyle(.borderless)
                                .disabled(!runtime.isRunning)
                                .accessibilityLabel(translations.get("runtimeActionStop", fallback: "Stop"))
                                .help(translations.get("runtimeActionStop", fallback: "Stop"))
                                Button { pending = RuntimeOperation(runtime: runtime, operation: "restart") } label: {
                                    Image(systemName: "arrow.clockwise.circle")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel(translations.get("runtimeActionRestart", fallback: "Restart"))
                                .help(translations.get("runtimeActionRestart", fallback: "Restart"))
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("serverModuleRuntime", fallback: "Runtime"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .confirmationDialog(
            pending.map { operationLabel($0.operation) } ?? "",
            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
            titleVisibility: .visible
        ) {
            if let pending {
                Button(operationLabel(pending.operation), role: pending.operation == "stop" ? .destructive : nil) {
                    self.pending = nil
                    Task {
                        _ = await store.operate(
                            runtimeId: pending.runtime.runtimeId,
                            operation: pending.operation,
                            failureFallback: translations.get("commonOperationFailed", fallback: "Operation failed")
                        )
                    }
                }
                Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { self.pending = nil }
            }
        } message: {
            if let pending { Text(pending.runtime.name) }
        }
        .alert(
            translations.get("commonError", fallback: "Error"),
            isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })
        ) {
            Button(translations.get("commonOk", fallback: "OK"), role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .task { await store.load() }
    }

    private func operationLabel(_ operation: String) -> String {
        switch operation {
        case "start": return translations.get("runtimeActionStart", fallback: "Start")
        case "stop": return translations.get("runtimeActionStop", fallback: "Stop")
        case "restart": return translations.get("runtimeActionRestart", fallback: "Restart")
        default: return operation
        }
    }
}

// MARK: - 监听进程

struct ProcessesView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = ProcessesStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var pendingStop: ProcessListeningRow?

    var body: some View {
        Group {
            if store.isLoading && store.processes.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.processes.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.processes.isEmpty {
                EmptyStateView(icon: "list.bullet", message: translations.get("processesEmptyTitle", fallback: "No processes"))
            } else {
                List {
                    Section(translations.get("operationsProcessesTitle", fallback: "Processes")) {
                        ForEach(store.processes) { process in
                            HStack(spacing: DesignTokens.spacingMd) {
                                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                    Text(process.name.isEmpty ? "\(process.processId)" : process.name)
                                        .font(.subheadline.weight(.medium))
                                    if !process.ports.isEmpty {
                                        Text(process.ports.map(String.init).joined(separator: ", "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Text("PID \(process.processId)")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                Button(role: .destructive) { pendingStop = process } label: {
                                    Label(translations.get("commonStop", fallback: "Stop"), systemImage: "stop.fill")
                                }
                                .buttonStyle(.borderless)
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("operationsProcessesTitle", fallback: "Processes"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .confirmationDialog(
            processStopTitle,
            isPresented: Binding(get: { pendingStop != nil }, set: { if !$0 { pendingStop = nil } }),
            titleVisibility: .visible
        ) {
            Button(translations.get("commonStop", fallback: "Stop"), role: .destructive) {
                guard let process = pendingStop else { return }
                pendingStop = nil
                Task {
                    _ = await store.stop(
                        pid: process.processId,
                        failureFallback: translations.get("commonOperationFailed", fallback: "Operation failed")
                    )
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingStop = nil }
        }
        .task { await store.load() }
    }

    private var processStopTitle: String {
        let name = pendingStop?.name.isEmpty == false ? pendingStop!.name : "\(pendingStop?.processId ?? 0)"
        return translations.get("processesStopConfirm", fallback: "Stop process {name}?")
            .replacingOccurrences(of: "{name}", with: name)
            .replacingOccurrences(of: "{0}", with: name)
    }
}

// MARK: - 磁盘管理

struct DiskManagementView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = DiskManagementStore(channel: MacOSDataChannel(channelManager: .shared))
    @StateObject private var capabilities = V261CapabilitiesStore(channel: MacOSDataChannel(channelManager: .shared))

    var body: some View {
        Group {
            if store.isLoading && store.snapshot.disks.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.snapshot.disks.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.snapshot.disks.isEmpty {
                EmptyStateView(icon: "internaldrive", message: translations.get("toolboxDiskEmptyTitle", fallback: "No disks"))
            } else {
                List {
                    if let deps = capabilities.diskDependencies, !deps.installed {
                        Section {
                            HStack(spacing: DesignTokens.spacingSm) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(DesignTokens.semanticWarning)
                                Text(translations.get(
                                    "toolboxDiskDependenciesMissing",
                                    fallback: "Partition tools are not installed on this host. Disk partitioning actions are unavailable."
                                ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Section(translations.get("toolboxDiskOverviewTitle", fallback: "Disk Overview")) {
                        InfoLine(label: translations.get("toolboxDiskTotalLabel", fallback: "Total disks"), value: "\(store.snapshot.totalDisks)")
                        InfoLine(
                            label: translations.get("toolboxDiskCapacityLabel", fallback: "Total capacity"),
                            value: ByteCountFormatter.string(fromByteCount: store.snapshot.totalCapacity, countStyle: .file)
                        )
                    }
                    Section(translations.get("toolboxDiskDataSectionTitle", fallback: "Disks")) {
                        ForEach(store.snapshot.disks) { disk in
                            VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                HStack(spacing: DesignTokens.spacingSm) {
                                    Text(disk.device).font(.subheadline.weight(.medium))
                                    if disk.isSystem {
                                        StatusBadge(text: translations.get("toolboxDiskSystemSectionTitle", fallback: "System"), color: DesignTokens.semanticInfo)
                                    }
                                    Spacer()
                                    Text(disk.size).font(.caption).monospacedDigit()
                                }
                                Text("\(disk.diskType) · \(disk.model)").font(.caption).foregroundStyle(.secondary)
                                Text(disk.mountPoint.isEmpty ? translations.get("toolboxDiskUnmountedLabel", fallback: "Not mounted") : disk.mountPoint)
                                    .font(.caption2).foregroundStyle(.secondary)
                                ProgressView(value: Double(min(max(disk.usePercent, 0), 100)), total: 100)
                                    .tint(GaugePalette.color(for: Double(disk.usePercent), base: DesignTokens.semanticSuccess))
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("toolboxDiskTitle", fallback: "Disk Management"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task {
                        await store.load()
                        await capabilities.loadDiskDependencies()
                    }
                } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .task {
            await store.load()
            await capabilities.loadDiskDependencies()
        }
    }
}

// MARK: - 工具箱

struct ToolboxView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = ToolboxStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var dns = ""
    @State private var notice: String?

    var body: some View {
        Form {
            Section(translations.get("toolboxDeviceOverviewTitle", fallback: "Device Overview")) {
                if store.isLoading && store.entries.isEmpty {
                    ProgressView().controlSize(.small)
                } else {
                    ForEach(store.entries) { entry in
                        InfoLine(label: entry.key, value: entry.value)
                    }
                }
            }
            Section(translations.get("toolboxDeviceDnsCheckTitle", fallback: "DNS Check")) {
                HStack(spacing: DesignTokens.spacingSm) {
                    TextField(translations.get("toolboxDeviceDnsLabel", fallback: "DNS server"), text: $dns)
                    Button {
                        Task {
                            let ok = await store.verifyDns(
                                dns,
                                failureFallback: translations.get("toolboxDeviceDnsUnreachable", fallback: "DNS is unreachable")
                            )
                            if ok {
                                $notice.showOperationNotice(translations.get("toolboxDeviceDnsReachable", fallback: "DNS reachable"))
                            }
                        }
                    } label: {
                        if store.isVerifying {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(translations.get("toolboxDeviceDnsCheckAction", fallback: "Verify DNS"))
                        }
                    }
                    .disabled(store.isVerifying || dns.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            if let errorMessage = store.errorMessage {
                Section {
                    Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(translations.get("toolboxCenterTitle", fallback: "Toolbox"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}

// MARK: - SSH 服务

struct SSHModuleView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = SSHServiceStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var pendingOperation: String?
    @State private var notice: String?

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
                    InfoLine(label: translations.get("sshPortLabel", fallback: "Port"), value: store.info.port.isEmpty ? "--" : store.info.port)
                    if !store.info.listenAddress.isEmpty {
                        InfoLine(label: translations.get("sshListenAddressLabel", fallback: "Listen Address"), value: store.info.listenAddress)
                    }
                    HStack(spacing: DesignTokens.spacingMd) {
                        Button(translations.get("sshStartAction", fallback: "Start")) { pendingOperation = "start" }
                        Button(translations.get("sshStopAction", fallback: "Stop"), role: .destructive) { pendingOperation = "stop" }
                        Button(translations.get("sshRestartAction", fallback: "Restart")) { pendingOperation = "restart" }
                    }
                } else {
                    Text(translations.get("sshNotInstalled", fallback: "SSH service is not installed")).foregroundStyle(.secondary)
                }
            }
            Section(translations.get("sshSettingsRawFileSectionTitle", fallback: "Raw File")) {
                TextEditor(text: $store.config)
                    .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                    .frame(minHeight: 260)
                HStack {
                    Spacer()
                    Button {
                        Task {
                            let ok = await store.saveConfig(failureFallback: translations.get("commonSaveFailed", fallback: "Save failed"))
                            if ok {
                                $notice.showOperationNotice(translations.get("commonSaveSuccess", fallback: "Saved"))
                            }
                        }
                    } label: {
                        if store.isSaving { ProgressView().controlSize(.small) } else { Text(translations.get("commonSave", fallback: "Save")) }
                    }
                    .disabled(store.isSaving || !store.hasUnsavedChanges)
                }
            }
            if let errorMessage = store.errorMessage {
                Section {
                    Text(errorMessage).font(.caption).foregroundStyle(DesignTokens.semanticDanger)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(translations.get("serverModuleSsh", fallback: "SSH Service"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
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
                        let ok = await store.operate(operation, failureFallback: translations.get("commonOperationFailed", fallback: "Operation failed"))
                        if ok { $notice.showOperationNotice(translations.get("commonOperationSuccess", fallback: "Operation succeeded")) }
                    }
                }
                Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingOperation = nil }
            }
        }
        .operationNotice(notice)
        .task { await store.load() }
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

// MARK: - OpenResty

struct OpenrestyView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = OpenrestyStore(channel: MacOSDataChannel(channelManager: .shared))

    var body: some View {
        Group {
            if store.isLoading && store.snapshot.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.snapshot.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else {
                List {
                    Section(translations.get("openrestyPageTitle", fallback: "OpenResty")) {
                        InfoLine(label: translations.get("commonStatus", fallback: "Status"), value: store.snapshot.status.isEmpty ? "--" : store.snapshot.status)
                    }
                    if !store.snapshot.modulesText.isEmpty {
                        Section(translations.get("openrestyModulesTitle", fallback: "Modules")) {
                            Text(store.snapshot.modulesText).font(.system(size: DesignTokens.fontMono, design: .monospaced)).textSelection(.enabled)
                        }
                    }
                    if !store.snapshot.httpsText.isEmpty {
                        Section(translations.get("websitesHttpsTitle", fallback: "HTTPS")) {
                            Text(store.snapshot.httpsText).font(.system(size: DesignTokens.fontMono, design: .monospaced)).textSelection(.enabled)
                        }
                    }
                    if !store.snapshot.configContent.isEmpty {
                        Section(translations.get("openrestyConfigTitle", fallback: "Configuration")) {
                            Text(store.snapshot.configContent).font(.system(size: DesignTokens.fontMono, design: .monospaced)).textSelection(.enabled)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("openrestyPageTitle", fallback: "OpenResty"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .task { await store.load() }
    }
}

// MARK: - 主机资源与分组

struct HostAssetsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = HostAssetsStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var selectedTerminalHostId: Int?
    @State private var showTerminal = false

    var body: some View {
        Group {
            if store.isLoading && store.hosts.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.hosts.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.hosts.isEmpty {
                EmptyStateView(icon: "server.rack", message: translations.get("hostAssetsEmptyTitle", fallback: "No hosts"))
            } else {
                List {
                    Section(translations.get("serverModuleHostAssets", fallback: "Host Assets")) {
                        ForEach(store.hosts) { host in
                            HStack(spacing: DesignTokens.spacingMd) {
                                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                    HStack(spacing: DesignTokens.spacingSm) {
                                        Text(host.name).font(.subheadline.weight(.medium))
                                        StatusBadge(text: host.status, color: StatusPalette.serviceStatus(host.status))
                                    }
                                    Text("\(host.addr):\(host.port) · \(host.user)").font(.caption).foregroundStyle(.secondary)
                                    if !host.group.isEmpty || !host.osType.isEmpty {
                                        Text([host.group, host.osType].filter { !$0.isEmpty }.joined(separator: " · "))
                                            .font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Button {
                                    selectedTerminalHostId = host.hostId
                                    showTerminal = true
                                } label: {
                                    Label(translations.get("serverModuleTerminal", fallback: "Terminal"), systemImage: "terminal")
                                }
                                .buttonStyle(.borderless)
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("serverModuleHostAssets", fallback: "Host Assets"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .sheet(isPresented: $showTerminal) {
            HostTerminalView(hostId: selectedTerminalHostId)
                .frame(minWidth: 720, minHeight: 460)
        }
        .task { await store.load() }
    }
}

struct GroupsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = GroupsStore(channel: MacOSDataChannel(channelManager: .shared), groupType: "host")
    @State private var showCreate = false
    @State private var groupName = ""
    @State private var pendingDelete: GroupRow?

    var body: some View {
        Group {
            if store.isLoading && store.groups.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.groups.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.groups.isEmpty {
                EmptyStateView(icon: "folder.badge.gearshape", message: translations.get("groupEmptyTitle", fallback: "No groups"))
            } else {
                List {
                    Section(translations.get("serverModuleGroup", fallback: "Host Groups")) {
                        ForEach(store.groups) { group in
                            HStack(spacing: DesignTokens.spacingMd) {
                                Text(group.name.isEmpty ? "\(group.groupId)" : group.name).font(.subheadline.weight(.medium))
                                Spacer()
                                Text("#\(group.groupId)").font(.caption).monospacedDigit().foregroundStyle(.secondary)
                                if !group.isDefault {
                                    Button(role: .destructive) { pendingDelete = group } label: {
                                        Image(systemName: "trash")
                                    }
                                    .buttonStyle(.borderless)
                                    .accessibilityLabel(translations.get("commonDelete", fallback: "Delete"))
                                    .help(translations.get("commonDelete", fallback: "Delete"))
                                }
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("serverModuleGroup", fallback: "Host Groups"))
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button { groupName = ""; showCreate = true } label: {
                    Label(translations.get("commonCreate", fallback: "Add"), systemImage: "plus")
                }
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .alert(translations.get("groupCreateTitle", fallback: "New Group"), isPresented: $showCreate) {
            TextField(translations.get("commonName", fallback: "Name"), text: $groupName)
            Button(translations.get("commonSave", fallback: "Save")) {
                let nextName = groupName
                Task { _ = await store.saveGroup(name: nextName, failureFallback: translations.get("commonSaveFailed", fallback: "Save failed")) }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) {}
        }
        .confirmationDialog(
            translations.get("commonDeleteConfirm", fallback: "Delete this group?"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let group = pendingDelete {
                Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                    pendingDelete = nil
                    Task { _ = await store.deleteGroup(id: group.groupId, failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")) }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDelete = nil }
        }
        .task { await store.load() }
    }
}

// MARK: - 命令库与脚本库

struct CommandsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = CommandsStore(channel: MacOSDataChannel(channelManager: .shared))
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
                EmptyStateView(icon: "text.badge.plus", message: translations.get("commandEmptyTitle", fallback: "No commands"))
            } else {
                List {
                    Section(translations.get("serverModuleCommand", fallback: "Commands")) {
                        ForEach(store.commands) { item in
                            HStack(spacing: DesignTokens.spacingMd) {
                                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                    HStack(spacing: DesignTokens.spacingSm) {
                                        Text(item.name).font(.subheadline.weight(.medium))
                                        if !item.groupBelong.isEmpty {
                                            StatusBadge(text: item.groupBelong, color: DesignTokens.moduleTerminal)
                                        }
                                    }
                                    Text(item.command)
                                        .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                        .textSelection(.enabled)
                                }
                                Spacer()
                                Button(role: .destructive) { pendingDelete = item } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel(translations.get("commonDelete", fallback: "Delete"))
                                .help(translations.get("commonDelete", fallback: "Delete"))
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("serverModuleCommand", fallback: "Commands"))
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button {
                    name = ""; commandText = ""; groupId = store.groups.first?.groupId ?? 0; showCreateSheet = true
                } label: {
                    Label(translations.get("commonCreate", fallback: "Add"), systemImage: "plus")
                }
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            VStack(alignment: .leading, spacing: DesignTokens.spacingMd) {
                Text(translations.get("commandCreateTitle", fallback: "New Command")).font(.headline)
                Form {
                    TextField(translations.get("commonName", fallback: "Name"), text: $name)
                    TextField(translations.get("commandContentLabel", fallback: "Command"), text: $commandText, axis: .vertical)
                        .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                    if !store.groups.isEmpty {
                        Picker(translations.get("commonGroup", fallback: "Group"), selection: $groupId) {
                            ForEach(store.groups) { group in Text(group.name).tag(group.groupId) }
                        }
                    }
                }
                .formStyle(.grouped)
                HStack {
                    Spacer()
                    Button(translations.get("commonCancel", fallback: "Cancel")) { showCreateSheet = false }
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
                    .buttonStyle(.borderedProminent)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || commandText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(DesignTokens.spacingLg)
            .frame(width: 440, height: 320)
        }
        .confirmationDialog(
            translations.get("commonDeleteConfirm", fallback: "Delete this command?"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let item = pendingDelete {
                Button(translations.get("commonDelete", fallback: "Delete"), role: .destructive) {
                    pendingDelete = nil
                    Task { _ = await store.deleteCommand(id: item.commandId, failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")) }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDelete = nil }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}

struct ScriptLibraryView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = ScriptLibraryStore(channel: MacOSDataChannel(channelManager: .shared))
    @State private var pendingDelete: ScriptRow?
    @State private var notice: String?

    var body: some View {
        Group {
            if store.isLoading && store.scripts.isEmpty {
                LoadingView()
            } else if let errorMessage = store.errorMessage, store.scripts.isEmpty {
                ErrorView(message: errorMessage) { Task { await store.load() } }
            } else if store.scripts.isEmpty {
                EmptyStateView(icon: "scroll", message: translations.get("scriptLibraryEmptyTitle", fallback: "No scripts"))
            } else {
                List {
                    Section(translations.get("serverModuleScriptLibrary", fallback: "Script Library")) {
                        ForEach(store.scripts) { script in
                            HStack(spacing: DesignTokens.spacingMd) {
                                VStack(alignment: .leading, spacing: DesignTokens.spacingXs) {
                                    HStack(spacing: DesignTokens.spacingSm) {
                                        Text(script.label.isEmpty ? script.name : script.label).font(.subheadline.weight(.medium))
                                        if script.isSystem {
                                            StatusBadge(text: translations.get("commonSystem", fallback: "System"), color: DesignTokens.semanticInfo)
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
                                    Button(role: .destructive) { pendingDelete = script } label: { Image(systemName: "trash") }
                                        .buttonStyle(.borderless)
                                        .accessibilityLabel(translations.get("commonDelete", fallback: "Delete"))
                                        .help(translations.get("commonDelete", fallback: "Delete"))
                                }
                            }
                            .padding(.vertical, DesignTokens.spacingXs / 2)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("serverModuleScriptLibrary", fallback: "Script Library"))
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button {
                    Task {
                        let ok = await store.syncScripts(failureFallback: translations.get("commonOperationFailed", fallback: "Sync failed"))
                        if ok { $notice.showOperationNotice(translations.get("commonOperationSuccess", fallback: "Synced")) }
                    }
                } label: {
                    if store.isSyncing { ProgressView().controlSize(.small) } else { Label(translations.get("commonSync", fallback: "Sync"), systemImage: "arrow.triangle.2.circlepath") }
                }
                .disabled(store.isSyncing)
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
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
                    Task { _ = await store.deleteScripts(ids: [script.scriptId], failureFallback: translations.get("commonDeleteFailed", fallback: "Delete failed")) }
                }
            }
            Button(translations.get("commonCancel", fallback: "Cancel"), role: .cancel) { pendingDelete = nil }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}

// MARK: - 主机诊断与独立主机终端

struct HostDiagnosticsView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = HostDiagnosticsStore(channel: MacOSDataChannel(channelManager: .shared))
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
                        HStack(spacing: DesignTokens.spacingMd) {
                            Button {
                                Task {
                                    if await store.captureProfile(type: "cpu") {
                                        $notice.showOperationNotice(translations.get("commonOperationSuccess", fallback: "Profile capture started"))
                                    }
                                }
                            } label: {
                                Label(translations.get("hostDiagnosticsCaptureCpu", fallback: "Capture CPU Profile (10s)"), systemImage: "waveform.path.ecg")
                            }
                            .disabled(store.isCapturing)
                            Button {
                                Task {
                                    if await store.captureProfile(type: "heap") {
                                        $notice.showOperationNotice(translations.get("commonOperationSuccess", fallback: "Profile capture started"))
                                    }
                                }
                            } label: {
                                Label(translations.get("hostDiagnosticsCaptureHeap", fallback: "Capture Heap Profile"), systemImage: "memorychip")
                            }
                            .disabled(store.isCapturing)
                        }
                    }
                    if !store.state.goroutinesText.isEmpty {
                        Section(translations.get("hostDiagnosticsGoroutinesTitle", fallback: "Goroutines")) {
                            Text(store.state.goroutinesText)
                                .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(translations.get("hostDiagnosticsTitle", fallback: "Host Diagnostics"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button { Task { await store.load() } } label: {
                    Label(translations.get("commonRefresh", fallback: "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)
            }
        }
        .operationNotice(notice)
        .task { await store.load() }
    }
}

struct HostTerminalView: View {
    @EnvironmentObject private var translations: TranslationsManager
    @StateObject private var store = HostTerminalSessionStore(channel: MacOSDataChannel(channelManager: .shared))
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
                Button { store.clearOutput() } label: {
                    Label(translations.get("containerActionCleanLog", fallback: "Clear"), systemImage: "trash").labelStyle(.iconOnly)
                }
                .disabled(store.output.isEmpty)
                .help(translations.get("containerActionCleanLog", fallback: "Clear"))
                if store.sessionId != nil {
                    Button { Task { await store.close() } } label: {
                        Label(translations.get("containerTerminalDisconnect", fallback: "Disconnect"), systemImage: "xmark.circle").labelStyle(.iconOnly)
                    }
                    .help(translations.get("containerTerminalDisconnect", fallback: "Disconnect"))
                } else {
                    Button { Task { await store.connect(hostId: hostId) } } label: {
                        Label(translations.get("containerTerminalConnect", fallback: "Connect"), systemImage: "bolt.horizontal.circle").labelStyle(.iconOnly)
                    }
                    .help(translations.get("containerTerminalConnect", fallback: "Connect"))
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
            .background(Color(nsColor: .textBackgroundColor))

            HStack(spacing: DesignTokens.spacingSm) {
                TextField(translations.get("terminalWorkbenchCommand", fallback: "Command"), text: $commandInput)
                    .font(.system(size: DesignTokens.fontMono, design: .monospaced))
                    .onSubmit { submit() }
                    .disabled(store.sessionId == nil)
                Button { submit() } label: {
                    Image(systemName: "arrow.up.circle.fill").font(.title2)
                }
                .buttonStyle(.borderless)
                .disabled(store.sessionId == nil || commandInput.isEmpty)
                .accessibilityLabel(translations.get("commonSend", fallback: "Send"))
                .help(translations.get("commonSend", fallback: "Send"))
            }
            .padding(.horizontal, DesignTokens.spacingLg)
            .padding(.vertical, DesignTokens.spacingSm)
            .background(.bar)
        }
        .navigationTitle(translations.get("serverModuleTerminal", fallback: "Terminal"))
        .task { await store.connect(hostId: hostId) }
        .onDisappear { Task { await store.close() } }
    }

    private func submit() {
        let line = commandInput + "\r"
        commandInput = ""
        Task { await store.send(line) }
    }
}
