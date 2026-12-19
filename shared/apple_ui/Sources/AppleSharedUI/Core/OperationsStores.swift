import Combine
import Foundation

// MARK: - 共享错误检查

private func ensureSuccess(_ raw: Any?, fallback: String) throws {
    if let flag = raw as? Bool {
        if !flag { throw OperationsActionError.failed(fallback) }
        return
    }
    let payload = raw as? [String: Any] ?? [:]
    if payload["success"] as? Bool != true {
        throw OperationsActionError.failed(payload["error"] as? String ?? fallback)
    }
}

// MARK: - 运行环境

@MainActor
public final class RuntimesStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var runtimes: [RuntimeRow] = []
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getRuntimes", arguments: nil)
            runtimes = (raw as? [[String: Any]] ?? []).map(RuntimeRow.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func operate(runtimeId: Int, operation: String, failureFallback: String) async -> Bool {
        do {
            let raw = try await channel.invoke(
                "operateRuntime",
                arguments: ["id": runtimeId, "operation": operation]
            )
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 监听进程

@MainActor
public final class ProcessesStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var processes: [ProcessListeningRow] = []
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getListeningProcesses", arguments: nil)
            processes = (raw as? [[String: Any]] ?? []).compactMap(ProcessListeningRow.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func stop(pid: Int, failureFallback: String) async -> Bool {
        do {
            let raw = try await channel.invoke(
                "stopListeningProcess",
                arguments: ["pid": pid]
            )
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 磁盘管理

@MainActor
public final class DiskManagementStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var snapshot = DiskSnapshot()
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getToolboxDiskSnapshot", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            let disks = (payload["disks"] as? [[String: Any]] ?? []).compactMap(DiskRow.init(payload:))
            let unpartitioned = (payload["unpartitioned"] as? [[String: Any]] ?? [])
                .compactMap(UnpartitionedDiskRow.init(payload:))
            snapshot = DiskSnapshot(
                totalDisks: (payload["totalDisks"] as? NSNumber)?.intValue ?? disks.count,
                totalCapacity: (payload["totalCapacity"] as? NSNumber)?.int64Value ?? 0,
                disks: disks,
                unpartitioned: unpartitioned
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - 工具箱

@MainActor
public final class ToolboxStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var entries: [ToolboxEntry] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isVerifying = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getDeviceSnapshot", arguments: nil)
            entries = flattenToEntries(raw)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func verifyDns(_ dns: String, failureFallback: String) async -> Bool {
        let server = dns.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !server.isEmpty else { return false }
        isVerifying = true
        defer { isVerifying = false }
        do {
            let raw = try await channel.invoke("verifyToolboxDns", arguments: ["dns": server])
            try ensureSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - SSH 服务

@MainActor
public final class SSHServiceStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var info = SshServiceInfo()
    @Published public private(set) var originalConfig = ""
    @Published public var config = ""
    @Published public private(set) var isLoading = false
    @Published public private(set) var isSaving = false
    @Published public var errorMessage: String?

    public var hasUnsavedChanges: Bool {
        config != originalConfig && !config.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let infoRaw = try await channel.invoke("getSshInfo", arguments: nil)
            if let dict = infoRaw as? [String: Any], let parsed = SshServiceInfo(payload: dict) {
                info = parsed
            } else {
                info = SshServiceInfo()
            }
            let configRaw = try await channel.invoke("getSshConfig", arguments: nil)
            let text = configRaw as? String ?? ""
            config = text
            originalConfig = text
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func operate(_ operation: String, failureFallback: String) async -> Bool {
        do {
            let raw = try await channel.invoke("operateSsh", arguments: ["operation": operation])
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func saveConfig(failureFallback: String) async -> Bool {
        isSaving = true
        defer { isSaving = false }
        do {
            let raw = try await channel.invoke("saveSshConfig", arguments: ["value": config])
            try ensureSuccess(raw, fallback: failureFallback)
            originalConfig = config
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - OpenResty

@MainActor
public final class OpenrestyStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var snapshot = OpenrestySnapshot()
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getOpenrestySnapshot", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            snapshot = OpenrestySnapshot(
                status: payload["status"] as? String ?? "",
                configContent: payload["configContent"] as? String ?? "",
                modulesText: stringifyPayloadValue(payload["modules"]),
                httpsText: stringifyPayloadValue(payload["https"])
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - 主机资源

@MainActor
public final class HostAssetsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var hosts: [HostAssetRow] = []
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHostAssets", arguments: nil)
            hosts = (raw as? [[String: Any]] ?? []).map(HostAssetRow.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - 分组

@MainActor
public final class GroupsStore: ObservableObject {
    private let channel: any DataChannel
    public let groupType: String
    @Published public private(set) var groups: [GroupRow] = []
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel, groupType: String = "host") {
        self.channel = channel
        self.groupType = groupType
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getGroups", arguments: ["type": groupType])
            groups = (raw as? [[String: Any]] ?? []).compactMap(GroupRow.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func saveGroup(id: Int? = nil, name: String, isDefault: Bool = false, failureFallback: String) async -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        var args: [String: Any] = ["type": groupType, "name": trimmed, "isDefault": isDefault]
        if let id { args["id"] = id }
        do {
            let raw = try await channel.invoke("saveNativeGroup", arguments: args)
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func deleteGroup(id: Int, failureFallback: String) async -> Bool {
        do {
            let raw = try await channel.invoke("deleteNativeGroup", arguments: ["id": id, "type": groupType])
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 命令库

@MainActor
public final class CommandsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var commands: [CommandRow] = []
    @Published public private(set) var groups: [GroupRow] = []
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let commandsRaw = try await channel.invoke("getCommands", arguments: ["type": "command"])
            if let dict = commandsRaw as? [String: Any],
               let err = dict["error"] as? String, !err.isEmpty {
                errorMessage = err
                return
            }
            guard let commandsArray = commandsRaw as? [[String: Any]] else {
                errorMessage = AppleBilingualStrings.resolve("invalidCommandsResponse", fallback: "Invalid commands response", using: nil)
                return
            }
            commands = commandsArray.map(CommandRow.init(payload:))
            let groupsRaw = try await channel.invoke("getGroups", arguments: ["type": "command"])
            if let groupsArray = groupsRaw as? [[String: Any]] {
                groups = groupsArray.compactMap(GroupRow.init(payload:))
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func saveCommand(
        id: Int? = nil,
        name: String,
        command: String,
        groupId: Int,
        type: String = "command",
        failureFallback: String
    ) async -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCommand = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !trimmedCommand.isEmpty else { return false }
        var args: [String: Any] = [
            "name": trimmedName,
            "command": trimmedCommand,
            "groupID": groupId,
            "type": type,
        ]
        if let id, id > 0 {
            args["id"] = id
        }
        do {
            let raw = try await channel.invoke("saveCommand", arguments: args)
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func createCommand(name: String, command: String, groupId: Int, failureFallback: String) async -> Bool {
        await saveCommand(id: nil, name: name, command: command, groupId: groupId, failureFallback: failureFallback)
    }

    public func deleteCommand(id: Int, failureFallback: String) async -> Bool {
        do {
            let raw = try await channel.invoke("deleteCommand", arguments: ["id": id])
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 脚本库

@MainActor
public final class ScriptLibraryStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var scripts: [ScriptRow] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isSyncing = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getScripts", arguments: ["page": 1, "pageSize": 100])
            if let dict = raw as? [String: Any],
               let err = dict["error"] as? String, !err.isEmpty {
                errorMessage = err
                return
            }
            guard let array = raw as? [[String: Any]] else {
                errorMessage = AppleBilingualStrings.resolve("invalidScriptsResponse", fallback: "Invalid scripts response", using: nil)
                return
            }
            scripts = array.map(ScriptRow.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func syncScripts(failureFallback: String) async -> Bool {
        isSyncing = true
        defer { isSyncing = false }
        do {
            let raw = try await channel.invoke("syncNativeScripts", arguments: nil)
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func deleteScript(id: Int? = nil, ids: [Int]? = nil, failureFallback: String) async -> Bool {
        var args: [String: Any] = [:]
        if let id, id > 0 {
            args["id"] = id
        }
        if let ids, !ids.isEmpty {
            args["ids"] = ids
        }
        guard !args.isEmpty else { return false }
        do {
            let raw = try await channel.invoke("deleteScript", arguments: args)
            try ensureSuccess(raw, fallback: failureFallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func deleteScripts(ids: [Int], failureFallback: String) async -> Bool {
        await deleteScript(ids: ids, failureFallback: failureFallback)
    }
}

// MARK: - 安全网关与面板 MFA 入口

@MainActor
public final class SecurityGatewayStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var state = SecurityGatewayState()
    @Published public private(set) var isLoading = false
    @Published public private(set) var isRollingBack = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getNativeSecurityGatewayState", arguments: nil)
            apply(raw)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func rollbackLatest() async -> Bool {
        isRollingBack = true
        defer { isRollingBack = false }
        do {
            let raw = try await channel.invoke("rollbackNativeSecurityGateway", arguments: nil)
            apply(raw)
            let payload = raw as? [String: Any] ?? [:]
            return payload["applied"] as? Bool == true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func apply(_ raw: Any?) {
        guard let payload = raw as? [String: Any] else {
            errorMessage = AppleBilingualStrings.resolve("invalidGatewayResponse", fallback: "Invalid gateway response", using: nil)
            return
        }
        let certs = (payload["certificates"] as? [[String: Any]] ?? [])
            .map(SecurityCertificateRow.init(payload:))
        let err = payload["error"] as? String
        let hasError = err?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        let rawRisks = (payload["risks"] as? [[String: Any]] ?? []).enumerated().map {
            SecurityRiskNotice(payload: $0.element, index: $0.offset)
        }
        // 加载失败时忽略默认 false 衍生的网关不可用高危误报。
        let risks = hasError
            ? rawRisks.filter { $0.title != "OpenResty status unavailable" }
            : rawRisks
        let snapshots = (payload["recentSnapshots"] as? [[String: Any]] ?? []).enumerated().map {
            SecurityGatewaySnapshot(payload: $0.element, index: $0.offset)
        }
        state = SecurityGatewayState(
            error: err,
            panelTlsEnabled: payload["panelTlsEnabled"] as? Bool ?? false,
            openRestyRunning: payload["openRestyRunning"] as? Bool ?? false,
            expiringCertificateCount: (payload["expiringCertificateCount"] as? NSNumber)?.intValue ?? 0,
            certificates: certs,
            risks: risks,
            recentSnapshots: snapshots
        )
        errorMessage = hasError ? err : nil
    }
}

@MainActor
public final class PanelMfaStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var entrance: PanelSecurityEntrance?
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHarmonyPanelEntrance", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            entrance = PanelSecurityEntrance(
                serverUrl: payload["serverUrl"] as? String ?? "",
                securityEntrance: payload["securityEntrance"] as? String ?? ""
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func openInBrowser() async -> Bool {
        guard let entrance else { return false }
        do {
            _ = try await channel.invoke(
                "openHarmonyPanelEntrance",
                arguments: [
                    "serverUrl": entrance.serverUrl,
                    "securityEntrance": entrance.securityEntrance,
                ]
            )
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 主机诊断与独立终端

@MainActor
public final class HostDiagnosticsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var state = HostDiagnosticsState()
    @Published public private(set) var isLoading = false
    @Published public private(set) var isCapturing = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load(includeGoroutines: Bool = false) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "getHostDiagnostics",
                arguments: ["includeGoroutines": includeGoroutines]
            )
            let payload = raw as? [String: Any] ?? [:]
            if payload["success"] as? Bool == false {
                let err = payload["error"] as? String ?? "Failed to load diagnostics"
                errorMessage = err
                return
            }
            state = HostDiagnosticsState(
                summaryEntries: flattenToEntries(payload["summary"]),
                goroutinesText: includeGoroutines ? stringifyPayloadValue(payload["goroutines"]) : ""
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func captureProfile(type: String, duration: Int = 10) async -> Bool {
        isCapturing = true
        defer { isCapturing = false }
        do {
            _ = try await channel.invoke(
                "captureNativeHostProfile",
                arguments: ["type": type, "duration": duration]
            )
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

@MainActor
public final class HostTerminalSessionStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var output = ""
    @Published public private(set) var status = "idle"
    @Published public private(set) var isConnecting = false
    @Published public private(set) var sessionId: String?
    @Published public var errorMessage: String?

    private var pollTask: Task<Void, Never>?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func connect(hostId: Int? = nil) async {
        guard sessionId == nil, !isConnecting else { return }
        isConnecting = true
        errorMessage = nil
        status = "connecting"
        defer { isConnecting = false }
        do {
            let args: [String: Any] = hostId.map { ["hostId": $0] } ?? [:]
            let raw = try await channel.invoke("openNativeHostTerminal", arguments: args)
            guard let id = raw as? String, !id.isEmpty else {
                status = "closed"
                errorMessage = "Missing terminal session ID"
                return
            }
            sessionId = id
            status = "connected"
            startPolling(sessionId: id)
        } catch {
            status = "closed"
            errorMessage = error.localizedDescription
        }
    }

    public func send(_ text: String) async {
        guard let sessionId, !text.isEmpty else { return }
        do {
            _ = try await channel.invoke(
                "writeNativeHostTerminal",
                arguments: ["sessionId": sessionId, "data": text]
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func resize(columns: Int, rows: Int) async {
        guard let sessionId, columns > 0, rows > 0 else { return }
        _ = try? await channel.invoke(
            "resizeNativeHostTerminal",
            arguments: ["sessionId": sessionId, "columns": columns, "rows": rows]
        )
    }

    public func clearOutput() {
        output = ""
    }

    public func close() async {
        pollTask?.cancel()
        pollTask = nil
        let active = sessionId
        sessionId = nil
        status = "closed"
        if let active {
            _ = try? await channel.invoke(
                "closeNativeHostTerminal",
                arguments: ["sessionId": active]
            )
        }
    }

    private func startPolling(sessionId: String) {
        pollTask?.cancel()
        pollTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, self.sessionId == sessionId else { break }
                do {
                    let raw = try await self.channel.invoke(
                        "readNativeHostTerminal",
                        arguments: ["sessionId": sessionId]
                    )
                    if let payload = raw as? [String: Any] {
                        if let text = payload["text"] as? String {
                            self.output = text
                        }
                        if let nextStatus = payload["status"] as? String, !nextStatus.isEmpty {
                            self.status = nextStatus
                        }
                        if payload["closed"] as? Bool == true {
                            self.sessionId = nil
                            self.status = "closed"
                            break
                        }
                    }
                } catch {
                    self.errorMessage = error.localizedDescription
                    break
                }
                try? await Task.sleep(for: .milliseconds(350))
            }
        }
    }
}

// MARK: - 应用锁 / 存储 / 反馈 / 法律设置子页

@MainActor
public final class AppLockSettingsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var state = AppLockSettingsState()
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHarmonyAppLock", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            let modules = (payload["modules"] as? [[String: Any]] ?? [])
                .compactMap(AppLockModuleOption.init(payload:))
            state = AppLockSettingsState(
                enabled: payload["enabled"] as? Bool ?? false,
                lockOnAppOpen: payload["lockOnAppOpen"] as? Bool ?? true,
                lockOnProtectedModule: payload["lockOnProtectedModule"] as? Bool ?? true,
                relockAfterMinutes: (payload["relockAfterMinutes"] as? NSNumber)?.intValue ?? 5,
                protectedModuleIds: Set(payload["protectedModuleIds"] as? [String] ?? []),
                supported: payload["supported"] as? Bool ?? false,
                reason: payload["reason"] as? String,
                unlocked: payload["unlocked"] as? Bool ?? false,
                modules: modules
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func update(key: String, value: Any? = nil, reason: String = "", failureMessage: String = "") async -> Bool {
        var args: [String: Any] = ["key": key]
        if let value { args["value"] = value }
        if !reason.isEmpty { args["reason"] = reason }
        if !failureMessage.isEmpty { args["failureMessage"] = failureMessage }
        do {
            _ = try await channel.invoke("updateHarmonyAppLock", arguments: args)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

@MainActor
public final class StorageSettingsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var state = StorageSettingsState()
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHarmonyStorage", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            state = StorageSettingsState(
                strategy: payload["strategy"] as? String ?? "hybrid",
                maxSizeMB: (payload["maxSizeMB"] as? NSNumber)?.intValue ?? 100,
                statsEntries: flattenToEntries(payload["stats"]),
                usePicker: payload["usePicker"] as? Bool ?? false,
                folder: payload["folder"] as? String ?? ""
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func update(key: String, value: Any? = nil, failureMessage: String = "") async -> Bool {
        var args: [String: Any] = ["key": key]
        if let value { args["value"] = value }
        if !failureMessage.isEmpty { args["failureMessage"] = failureMessage }
        do {
            _ = try await channel.invoke("updateHarmonyStorage", arguments: args)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

@MainActor
public final class FeedbackSettingsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var state = FeedbackSettingsState()
    @Published public private(set) var logPreview = ""
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load(format: String = "humanReadable") async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHarmonyFeedback", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            state = FeedbackSettingsState(
                logLevel: payload["logLevel"] as? String ?? "info",
                levelLocked: payload["levelLocked"] as? Bool ?? false,
                levels: payload["levels"] as? [String] ?? ["info", "warning", "error"],
                channelTitleKey: payload["channelTitleKey"] as? String ?? "releaseChannelRelease"
            )
            logPreview = try await channel.invoke("getHarmonyLogPreview", arguments: ["format": format]) as? String ?? ""
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func updateLogLevel(_ level: String) async -> Bool {
        do {
            _ = try await channel.invoke("updateHarmonyLogLevel", arguments: ["level": level])
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func copyTemplate(_ template: String) async -> Bool {
        do {
            _ = try await channel.invoke("copyHarmonyFeedbackTemplate", arguments: ["template": template])
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func exportLogs(format: String = "humanReadable") async -> String? {
        do {
            let raw = try await channel.invoke("exportHarmonyLogs", arguments: ["format": format])
            let payload = raw as? [String: Any] ?? [:]
            if payload["success"] as? Bool == true {
                errorMessage = nil
                return payload["displayName"] as? String
            }
            if payload["wasCancelled"] as? Bool == true {
                return nil
            }
            errorMessage = payload["errorMessage"] as? String
            return nil
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    public func clearLogs() async -> Bool {
        do {
            _ = try await channel.invoke("clearHarmonyLogs", arguments: nil)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

@MainActor
public final class LegalDocumentsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var documents: [LegalDocumentItem] = []
    @Published public private(set) var licensePackages: [String] = []
    @Published public private(set) var selectedPackageLicenses: [String] = []
    @Published public private(set) var isLoading = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func loadDocuments() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHarmonyLegalDocuments", arguments: nil)
            documents = (raw as? [[String: Any]] ?? []).compactMap(LegalDocumentItem.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func openDocument(id: String) async {
        do {
            _ = try await channel.invoke("openHarmonyLegalDocument", arguments: ["id": id])
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func loadLicensePackages() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHarmonyLicensePackages", arguments: nil)
            licensePackages = raw as? [String] ?? []
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func loadPackageLicenses(_ packageName: String) async {
        do {
            let raw = try await channel.invoke(
                "getHarmonyPackageLicenses",
                arguments: ["package": packageName]
            )
            selectedPackageLicenses = raw as? [String] ?? []
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
