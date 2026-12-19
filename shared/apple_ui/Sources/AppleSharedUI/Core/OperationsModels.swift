import Foundation

// MARK: - 运行环境

public struct RuntimeRow: Identifiable, Hashable, Sendable {
    public let runtimeId: Int
    public let name: String
    public let type: String
    public let version: String
    public let status: String
    public let port: String
    public let image: String
    public let containerStatus: String
    public let remark: String

    public var id: Int { runtimeId }

    public var isRunning: Bool {
        status.lowercased().contains("running")
    }

    public init(payload: [String: Any]) {
        runtimeId = (payload["id"] as? NSNumber)?.intValue ?? 0
        name = payload["name"] as? String ?? ""
        type = payload["type"] as? String ?? ""
        version = payload["version"] as? String ?? ""
        status = payload["status"] as? String ?? ""
        port = payload["port"] as? String ?? ""
        image = payload["image"] as? String ?? ""
        containerStatus = payload["containerStatus"] as? String ?? ""
        remark = payload["remark"] as? String ?? ""
    }
}

public struct RuntimeOperation: Identifiable, Sendable {
    public let id = UUID()
    public let runtime: RuntimeRow
    public let operation: String

    public init(runtime: RuntimeRow, operation: String) {
        self.runtime = runtime
        self.operation = operation
    }
}

// MARK: - 监听进程

public struct ProcessListeningRow: Identifiable, Hashable, Sendable {
    public let processId: Int
    public let name: String
    public let protocolName: String
    public let ports: [Int]

    public var id: Int { processId }

    public init(processId: Int, name: String, protocolName: String = "", ports: [Int]) {
        self.processId = processId
        self.name = name
        self.protocolName = protocolName
        self.ports = ports
    }

    public init?(payload: [String: Any]) {
        guard let pid = (payload["pid"] as? NSNumber)?.intValue else { return nil }
        processId = pid
        name = payload["name"] as? String ?? ""
        protocolName = payload["protocol"] as? String ?? ""
        ports = (payload["ports"] as? [Any])?.compactMap {
            ($0 as? NSNumber)?.intValue
        } ?? []
    }
}

// MARK: - 磁盘管理

public struct DiskRow: Identifiable, Hashable, Sendable {
    public let device: String
    public let model: String
    public let size: String
    public let diskType: String
    public let mountPoint: String
    public let usePercent: Int
    public let isSystem: Bool
    public let isMounted: Bool

    public var id: String { device }

    public init?(payload: [String: Any]) {
        guard let device = payload["device"] as? String, !device.isEmpty else { return nil }
        self.device = device
        model = payload["model"] as? String ?? ""
        size = payload["size"] as? String ?? ""
        diskType = payload["diskType"] as? String ?? ""
        mountPoint = payload["mountPoint"] as? String ?? ""
        usePercent = (payload["usePercent"] as? NSNumber)?.intValue ?? 0
        isSystem = payload["isSystem"] as? Bool ?? false
        isMounted = payload["isMounted"] as? Bool ?? false
    }
}

public struct UnpartitionedDiskRow: Identifiable, Hashable, Sendable {
    public let device: String
    public let model: String
    public let size: String
    public let diskType: String
    public let isRemovable: Bool

    public var id: String { device }

    public init?(payload: [String: Any]) {
        guard let device = payload["device"] as? String, !device.isEmpty else { return nil }
        self.device = device
        model = payload["model"] as? String ?? ""
        size = payload["size"] as? String ?? ""
        diskType = payload["diskType"] as? String ?? ""
        isRemovable = payload["isRemovable"] as? Bool ?? false
    }
}

public struct DiskSnapshot: Sendable {
    public let totalDisks: Int
    public let totalCapacity: Int64
    public let disks: [DiskRow]
    public let unpartitioned: [UnpartitionedDiskRow]

    public init(totalDisks: Int = 0, totalCapacity: Int64 = 0, disks: [DiskRow] = [], unpartitioned: [UnpartitionedDiskRow] = []) {
        self.totalDisks = totalDisks
        self.totalCapacity = totalCapacity
        self.disks = disks
        self.unpartitioned = unpartitioned
    }
}

// MARK: - 主机资源与分组

public struct HostAssetRow: Identifiable, Hashable, Sendable {
    public let hostId: Int
    public let name: String
    public let addr: String
    public let port: Int
    public let user: String
    public let group: String
    public let status: String
    public let osType: String
    public let osArch: String

    public var id: Int { hostId }

    public init(payload: [String: Any]) {
        hostId = (payload["id"] as? NSNumber)?.intValue ?? 0
        name = payload["name"] as? String ?? ""
        addr = payload["addr"] as? String ?? ""
        port = (payload["port"] as? NSNumber)?.intValue ?? 0
        user = payload["user"] as? String ?? ""
        group = payload["group"] as? String ?? ""
        status = payload["status"] as? String ?? ""
        osType = payload["osType"] as? String ?? ""
        osArch = payload["osArch"] as? String ?? ""
    }
}

public struct GroupRow: Identifiable, Hashable, Sendable {
    public let groupId: Int
    public let name: String
    public let isDefault: Bool

    public var id: Int { groupId }

    public init(groupId: Int, name: String, isDefault: Bool = false) {
        self.groupId = groupId
        self.name = name
        self.isDefault = isDefault
    }

    public init?(payload: [String: Any]) {
        guard let id = (payload["id"] as? NSNumber)?.intValue else { return nil }
        groupId = id
        name = payload["name"] as? String ?? ""
        isDefault = payload["isDefault"] as? Bool ?? false
    }
}

// MARK: - 工具箱 / SSH / OpenResty

public struct ToolboxEntry: Identifiable, Hashable, Sendable {
    public let key: String
    public let value: String

    public var id: String { key }
}

public struct SshServiceInfo: Sendable {
    public let isExist: Bool
    public let isActive: Bool
    public let port: String
    public let listenAddress: String

    public init(isExist: Bool = false, isActive: Bool = false, port: String = "", listenAddress: String = "") {
        self.isExist = isExist
        self.isActive = isActive
        self.port = port
        self.listenAddress = listenAddress
    }

    public init?(payload: [String: Any]) {
        guard payload["loadFailed"] as? Bool != true, payload["isExist"] != nil else { return nil }
        isExist = payload["isExist"] as? Bool ?? false
        isActive = payload["isActive"] as? Bool ?? false
        port = payload["port"] as? String ?? ""
        listenAddress = payload["listenAddress"] as? String ?? ""
    }
}

public struct OpenrestySnapshot: Sendable {
    public let status: String
    public let configContent: String
    public let modulesText: String
    public let httpsText: String

    public var isEmpty: Bool {
        status.isEmpty && configContent.isEmpty && modulesText.isEmpty && httpsText.isEmpty
    }

    public init(status: String = "", configContent: String = "", modulesText: String = "", httpsText: String = "") {
        self.status = status
        self.configContent = configContent
        self.modulesText = modulesText
        self.httpsText = httpsText
    }
}

// MARK: - 命令库与脚本库

public struct CommandRow: Identifiable, Hashable, Sendable {
    public let commandId: Int
    public let name: String
    public let command: String
    public let groupId: Int
    public let groupBelong: String

    public var id: Int { commandId }

    public init(payload: [String: Any]) {
        commandId = (payload["id"] as? NSNumber)?.intValue ?? 0
        name = payload["name"] as? String ?? ""
        command = payload["command"] as? String ?? ""
        groupId = (payload["groupID"] as? NSNumber)?.intValue ?? 0
        groupBelong = payload["groupBelong"] as? String ?? ""
    }
}

public struct ScriptRow: Identifiable, Hashable, Sendable {
    public let scriptId: Int
    public let name: String
    public let label: String
    public let description: String
    public let script: String
    public let isInteractive: Bool
    public let isSystem: Bool
    public let groupBelong: String
    public let createdAt: String

    public var id: Int { scriptId }

    public init(payload: [String: Any]) {
        scriptId = (payload["id"] as? NSNumber)?.intValue ?? 0
        name = payload["name"] as? String ?? ""
        label = payload["label"] as? String ?? ""
        description = payload["description"] as? String ?? ""
        script = payload["script"] as? String ?? ""
        isInteractive = payload["isInteractive"] as? Bool ?? false
        isSystem = payload["isSystem"] as? Bool ?? false
        if let list = payload["groupBelong"] as? [String] {
            groupBelong = list.joined(separator: ", ")
        } else {
            groupBelong = payload["groupBelong"] as? String ?? ""
        }
        createdAt = payload["createdAt"] as? String ?? ""
    }
}

// MARK: - 安全网关与 MFA

public struct SecurityRiskNotice: Identifiable, Hashable, Sendable {
    public let id: String
    public let level: String
    public let title: String
    public let message: String

    public init(payload: [String: Any], index: Int) {
        let level = payload["level"] as? String ?? "info"
        let title = payload["title"] as? String ?? ""
        let message = payload["message"] as? String ?? ""
        self.id = "\(index):\(level):\(title)"
        self.level = level
        self.title = title
        self.message = message
    }
}

public struct SecurityGatewaySnapshot: Identifiable, Hashable, Sendable {
    public let id: String
    public let scope: String
    public let title: String
    public let summary: String
    public let createdAt: String

    public init(payload: [String: Any], index: Int) {
        let scope = payload["scope"] as? String ?? ""
        let title = payload["title"] as? String ?? ""
        let createdAt = payload["createdAt"] as? String ?? ""
        self.id = "\(index):\(scope):\(createdAt)"
        self.scope = scope
        self.title = title
        self.summary = payload["summary"] as? String ?? ""
        self.createdAt = createdAt
    }
}

public struct SecurityCertificateRow: Identifiable, Hashable, Sendable {
    public let certId: Int
    public let primaryDomain: String
    public let status: String
    public let expireDate: String
    public let autoRenew: Bool

    public var id: String { certId > 0 ? "\(certId)" : primaryDomain }

    public init(payload: [String: Any]) {
        certId = (payload["id"] as? NSNumber)?.intValue ?? 0
        primaryDomain = payload["primaryDomain"] as? String ?? ""
        status = payload["status"] as? String ?? ""
        expireDate = payload["expireDate"] as? String ?? ""
        autoRenew = payload["autoRenew"] as? Bool ?? false
    }
}

public struct SecurityGatewayState: Sendable {
    public let error: String?
    public let panelTlsEnabled: Bool
    public let openRestyRunning: Bool
    public let expiringCertificateCount: Int
    public let certificates: [SecurityCertificateRow]
    public let risks: [SecurityRiskNotice]
    public let recentSnapshots: [SecurityGatewaySnapshot]

    public init(
        error: String? = nil,
        panelTlsEnabled: Bool = false,
        openRestyRunning: Bool = false,
        expiringCertificateCount: Int = 0,
        certificates: [SecurityCertificateRow] = [],
        risks: [SecurityRiskNotice] = [],
        recentSnapshots: [SecurityGatewaySnapshot] = []
    ) {
        self.error = error
        self.panelTlsEnabled = panelTlsEnabled
        self.openRestyRunning = openRestyRunning
        self.expiringCertificateCount = expiringCertificateCount
        self.certificates = certificates
        self.risks = risks
        self.recentSnapshots = recentSnapshots
    }
}

public struct PanelSecurityEntrance: Sendable {
    public let serverUrl: String
    public let securityEntrance: String

    public init(serverUrl: String = "", securityEntrance: String = "") {
        self.serverUrl = serverUrl
        self.securityEntrance = securityEntrance
    }
}

// MARK: - 主机诊断与终端

public struct HostDiagnosticsState: Sendable {
    public let summaryEntries: [ToolboxEntry]
    public let goroutinesText: String

    public var isEmpty: Bool {
        summaryEntries.isEmpty && goroutinesText.isEmpty
    }

    public init(summaryEntries: [ToolboxEntry] = [], goroutinesText: String = "") {
        self.summaryEntries = summaryEntries
        self.goroutinesText = goroutinesText
    }
}

// MARK: - 设置子页（应用锁、存储、反馈、法律）

public struct AppLockModuleOption: Identifiable, Hashable, Sendable {
    public let id: String
    public let titleKey: String

    public init?(payload: [String: Any]) {
        guard let id = payload["id"] as? String, !id.isEmpty else { return nil }
        self.id = id
        self.titleKey = payload["titleKey"] as? String ?? id
    }
}

public struct AppLockSettingsState: Sendable {
    public let enabled: Bool
    public let lockOnAppOpen: Bool
    public let lockOnProtectedModule: Bool
    public let relockAfterMinutes: Int
    public let protectedModuleIds: Set<String>
    public let supported: Bool
    public let reason: String?
    public let unlocked: Bool
    public let modules: [AppLockModuleOption]

    public init(
        enabled: Bool = false,
        lockOnAppOpen: Bool = true,
        lockOnProtectedModule: Bool = true,
        relockAfterMinutes: Int = 5,
        protectedModuleIds: Set<String> = [],
        supported: Bool = true,
        reason: String? = nil,
        unlocked: Bool = false,
        modules: [AppLockModuleOption] = []
    ) {
        self.enabled = enabled
        self.lockOnAppOpen = lockOnAppOpen
        self.lockOnProtectedModule = lockOnProtectedModule
        self.relockAfterMinutes = relockAfterMinutes
        self.protectedModuleIds = protectedModuleIds
        self.supported = supported
        self.reason = reason
        self.unlocked = unlocked
        self.modules = modules
    }
}

public struct StorageSettingsState: Sendable {
    public let strategy: String
    public let maxSizeMB: Int
    public let statsEntries: [ToolboxEntry]
    public let usePicker: Bool
    public let folder: String

    public init(
        strategy: String = "hybrid",
        maxSizeMB: Int = 100,
        statsEntries: [ToolboxEntry] = [],
        usePicker: Bool = false,
        folder: String = ""
    ) {
        self.strategy = strategy
        self.maxSizeMB = maxSizeMB
        self.statsEntries = statsEntries
        self.usePicker = usePicker
        self.folder = folder
    }
}

public struct FeedbackSettingsState: Sendable {
    public let logLevel: String
    public let levelLocked: Bool
    public let levels: [String]
    public let channelTitleKey: String

    public init(
        logLevel: String = "info",
        levelLocked: Bool = false,
        levels: [String] = ["debug", "info", "warning", "error"],
        channelTitleKey: String = "releaseChannelRelease"
    ) {
        self.logLevel = logLevel
        self.levelLocked = levelLocked
        self.levels = levels
        self.channelTitleKey = channelTitleKey
    }
}

public struct LegalDocumentItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let titleKey: String
    public let url: String

    public init?(payload: [String: Any]) {
        guard let id = payload["id"] as? String, !id.isEmpty,
              let url = payload["url"] as? String, !url.isEmpty else { return nil }
        self.id = id
        self.titleKey = payload["titleKey"] as? String ?? id
        self.url = url
    }
}

public enum OperationsActionError: LocalizedError, Sendable {
    case failed(String)

    public var errorDescription: String? {
        switch self {
        case .failed(let message): return message
        }
    }
}

func flattenToEntries(_ raw: Any?) -> [ToolboxEntry] {
    guard let payload = raw as? [String: Any] else { return [] }
    return payload.keys.sorted().compactMap { key in
        guard let value = payload[key] else { return nil }
        let formatted = stringifyPayloadValue(value)
        guard !formatted.isEmpty else { return nil }
        return ToolboxEntry(key: key, value: formatted)
    }
}

func stringifyPayloadValue(_ value: Any?) -> String {
    guard let value, !(value is NSNull) else { return "" }
    if let text = value as? String { return text }
    // ObjC 桥接下 NSNumber(0)/NSNumber(1) 对 `as? Bool` 恒成立，先用 CFBooleanGetTypeID 区分真布尔与数值。
    if let number = value as? NSNumber {
        if CFGetTypeID(number) == CFBooleanGetTypeID() {
            return number.boolValue ? "true" : "false"
        }
        return number.stringValue
    }
    if let flag = value as? Bool { return flag ? "true" : "false" }
    if let intValue = value as? Int { return String(intValue) }
    if let doubleValue = value as? Double { return String(doubleValue) }
    if let list = value as? [Any] {
        return list.map { stringifyPayloadValue($0) }.filter { !$0.isEmpty }.joined(separator: ", ")
    }
    if JSONSerialization.isValidJSONObject(value),
       let data = try? JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys]),
       let text = String(data: data, encoding: .utf8) {
        return text
    }
    return "\(value)"
}
