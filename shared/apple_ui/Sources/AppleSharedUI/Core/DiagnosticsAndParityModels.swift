import Foundation

// MARK: - 通用字段解析辅助

func dpInt(_ raw: Any?, default defaultValue: Int = 0) -> Int {
    if let value = raw as? Int { return value }
    if let number = raw as? NSNumber { return number.intValue }
    if let text = raw as? String, let parsed = Int(text) { return parsed }
    return defaultValue
}

func dpInt64(_ raw: Any?, default defaultValue: Int64 = 0) -> Int64 {
    if let value = raw as? Int64 { return value }
    if let value = raw as? Int { return Int64(value) }
    if let number = raw as? NSNumber { return number.int64Value }
    if let text = raw as? String, let parsed = Int64(text) { return parsed }
    return defaultValue
}

func dpDouble(_ raw: Any?, default defaultValue: Double = 0) -> Double {
    if let value = raw as? Double { return value }
    if let number = raw as? NSNumber { return number.doubleValue }
    if let text = raw as? String, let parsed = Double(text) { return parsed }
    return defaultValue
}

func dpBool(_ raw: Any?, default defaultValue: Bool = false) -> Bool {
    if let flag = raw as? Bool { return flag }
    if let number = raw as? NSNumber { return number.boolValue }
    return defaultValue
}

func dpString(_ raw: Any?) -> String {
    if let text = raw as? String { return text }
    if let number = raw as? NSNumber { return number.stringValue }
    return ""
}

func dpStringMap(_ raw: Any?) -> [String: String] {
    guard let dict = raw as? [String: Any] else { return [:] }
    var result: [String: String] = [:]
    for (key, value) in dict {
        let formatted = stringifyPayloadValue(value)
        if !formatted.isEmpty {
            result[key] = formatted
        }
    }
    return result
}

func dpFormatBytes(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: max(bytes, 0), countStyle: .file)
}

// MARK: - 存储透明化

public struct StoragePartitionSummary: Identifiable, Hashable, Sendable {
    public let id: String
    public let path: String
    public let fileCount: Int
    public let totalBytes: Int64
    public let clearable: Bool
    public let exportable: Bool
    public let encrypted: Bool
    public let includedInDiagnosticBundle: Bool
    public let details: [String: String]

    public var sortedDetails: [ToolboxEntry] {
        details.keys.sorted().map { ToolboxEntry(key: $0, value: details[$0] ?? "") }
    }

    public init(
        id: String,
        path: String = "",
        fileCount: Int = 0,
        totalBytes: Int64 = 0,
        clearable: Bool = false,
        exportable: Bool = false,
        encrypted: Bool = false,
        includedInDiagnosticBundle: Bool = false,
        details: [String: String] = [:]
    ) {
        self.id = id
        self.path = path
        self.fileCount = fileCount
        self.totalBytes = totalBytes
        self.clearable = clearable
        self.exportable = exportable
        self.encrypted = encrypted
        self.includedInDiagnosticBundle = includedInDiagnosticBundle
        self.details = details
    }

    public init?(payload: [String: Any]) {
        let id = dpString(payload["id"])
        guard !id.isEmpty else { return nil }
        self.id = id
        self.path = dpString(payload["path"])
        self.fileCount = dpInt(payload["fileCount"])
        self.totalBytes = dpInt64(payload["totalBytes"])
        self.clearable = dpBool(payload["clearable"])
        self.exportable = dpBool(payload["exportable"])
        self.encrypted = dpBool(payload["encrypted"])
        self.includedInDiagnosticBundle = dpBool(payload["includedInDiagnosticBundle"])
        self.details = dpStringMap(payload["details"])
    }
}

public struct MemoryCacheLiveStats: Hashable, Sendable {
    public let hitCount: Int
    public let missCount: Int
    public let hitRate: Double
    public let entryCount: Int
    public let totalBytes: Int64
    public let coalescedCount: Int
    public let inFlightCount: Int
    public let rawEntries: [ToolboxEntry]

    public var isEmpty: Bool {
        rawEntries.isEmpty && hitCount == 0 && missCount == 0 && entryCount == 0 && coalescedCount == 0 && inFlightCount == 0
    }

    public var hitRatePercentText: String {
        let percent: Double
        if hitRate > 0 && hitRate <= 1.0 {
            percent = hitRate * 100.0
        } else if hitRate > 1.0 {
            percent = hitRate
        } else {
            let total = hitCount + missCount
            percent = total > 0 ? (Double(hitCount) / Double(total)) * 100.0 : 0.0
        }
        return String(format: "%.1f%%", min(max(percent, 0), 100))
    }

    public init(
        hitCount: Int = 0,
        missCount: Int = 0,
        hitRate: Double = 0,
        entryCount: Int = 0,
        totalBytes: Int64 = 0,
        coalescedCount: Int = 0,
        inFlightCount: Int = 0,
        rawEntries: [ToolboxEntry] = []
    ) {
        self.hitCount = hitCount
        self.missCount = missCount
        self.hitRate = hitRate
        self.entryCount = entryCount
        self.totalBytes = totalBytes
        self.coalescedCount = coalescedCount
        self.inFlightCount = inFlightCount
        self.rawEntries = rawEntries
    }

    public init(payload: [String: Any]) {
        func lookupInt(_ keys: [String]) -> Int {
            for key in keys {
                if payload[key] != nil { return dpInt(payload[key]) }
            }
            return 0
        }
        func lookupInt64(_ keys: [String]) -> Int64 {
            for key in keys {
                if payload[key] != nil { return dpInt64(payload[key]) }
            }
            return 0
        }
        func lookupDouble(_ keys: [String]) -> Double {
            for key in keys {
                if payload[key] != nil { return dpDouble(payload[key]) }
            }
            return 0
        }
        hitCount = lookupInt(["hits", "hitCount", "cacheHits"])
        missCount = lookupInt(["misses", "missCount", "cacheMisses"])
        hitRate = lookupDouble(["hitRate", "hit_rate", "ratio"])
        entryCount = lookupInt(["entries", "entryCount", "size", "itemCount", "count"])
        totalBytes = lookupInt64(["bytes", "totalBytes", "memoryBytes", "sizeBytes"])
        coalescedCount = lookupInt(["coalesced", "coalescedCount", "deduplicated", "dedupCount", "mergedRequests", "inFlightCoalesced"])
        inFlightCount = lookupInt(["inFlight", "inFlightCount", "activeInFlight"])
        rawEntries = flattenToEntries(payload)
    }

    public init(details: [String: String]) {
        var anyMap: [String: Any] = [:]
        for (k, v) in details { anyMap[k] = v }
        self.init(payload: anyMap)
    }
}

public struct StorageTransparencySummary: Sendable {
    public let partitions: [StoragePartitionSummary]
    public let totalBytes: Int64
    public let isWeb: Bool
    public let generatedAt: String

    public init(
        partitions: [StoragePartitionSummary] = [],
        totalBytes: Int64 = 0,
        isWeb: Bool = false,
        generatedAt: String = ""
    ) {
        self.partitions = partitions
        self.totalBytes = totalBytes
        self.isWeb = isWeb
        self.generatedAt = generatedAt
    }

    public init(payload: [String: Any]) {
        let parsed = (payload["partitions"] as? [[String: Any]] ?? [])
            .compactMap(StoragePartitionSummary.init(payload:))
        partitions = parsed
        let reportedTotal = dpInt64(payload["totalBytes"])
        totalBytes = reportedTotal > 0 ? reportedTotal : parsed.reduce(0) { $0 + $1.totalBytes }
        isWeb = dpBool(payload["isWeb"])
        generatedAt = dpString(payload["generatedAt"])
    }
}

// MARK: - 脱敏故障诊断与反馈导出

public enum DiagnosticBundleFormat: String, CaseIterable, Identifiable, Sendable {
    case humanReadable
    case aiAgent

    public var id: String { rawValue }
}

public struct DiagnosticErrorEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public let errorId: String
    public let timestamp: String
    public let source: String
    public let message: String

    public init(id: String, errorId: String, timestamp: String, source: String, message: String) {
        self.id = id
        self.errorId = errorId
        self.timestamp = timestamp
        self.source = source
        self.message = message
    }

    public init(raw: Any, index: Int) {
        if let dict = raw as? [String: Any] {
            let errId = dpString(dict["id"].flatMap { $0 } ?? dict["errorId"])
            let ts = dpString(dict["timestamp"] ?? dict["time"] ?? dict["at"])
            let src = dpString(dict["source"] ?? dict["tag"] ?? dict["module"] ?? dict["category"])
            let msg = dpString(dict["message"] ?? dict["summary"] ?? dict["error"] ?? dict["detail"])
            self.id = errId.isEmpty ? "err-\(index)-\(ts)" : "\(index)-\(errId)"
            self.errorId = errId
            self.timestamp = ts
            self.source = src
            self.message = msg.isEmpty ? stringifyPayloadValue(dict) : msg
        } else {
            let text = dpString(raw)
            self.id = "err-\(index)"
            self.errorId = ""
            self.timestamp = ""
            self.source = ""
            self.message = text
        }
    }
}

public struct DiagnosticBreadcrumb: Identifiable, Hashable, Sendable {
    public let id: String
    public let timestamp: String
    public let category: String
    public let action: String
    public let detail: String

    public init(id: String, timestamp: String, category: String, action: String, detail: String) {
        self.id = id
        self.timestamp = timestamp
        self.category = category
        self.action = action
        self.detail = detail
    }

    public init(raw: Any, index: Int) {
        if let dict = raw as? [String: Any] {
            let ts = dpString(dict["timestamp"] ?? dict["time"] ?? dict["at"])
            let cat = dpString(dict["category"] ?? dict["type"] ?? dict["module"])
            let act = dpString(dict["action"] ?? dict["message"] ?? dict["name"] ?? dict["event"])
            let det = dpString(dict["detail"] ?? dict["target"] ?? dict["route"])
            self.id = "bc-\(index)-\(ts)"
            self.timestamp = ts
            self.category = cat
            self.action = act.isEmpty ? stringifyPayloadValue(dict) : act
            self.detail = det
        } else {
            self.id = "bc-\(index)"
            self.timestamp = ""
            self.category = ""
            self.action = dpString(raw)
            self.detail = ""
        }
    }
}

public struct DiagnosticSummary: Sendable {
    public let latestErrorId: String
    public let errorCount: Int
    public let breadcrumbCount: Int
    public let maxErrors: Int
    public let maxBreadcrumbs: Int
    public let errors: [DiagnosticErrorEntry]
    public let breadcrumbs: [DiagnosticBreadcrumb]
    public let logLevel: String
    public let levelLocked: Bool

    public init(
        latestErrorId: String = "",
        errorCount: Int = 0,
        breadcrumbCount: Int = 0,
        maxErrors: Int = 0,
        maxBreadcrumbs: Int = 0,
        errors: [DiagnosticErrorEntry] = [],
        breadcrumbs: [DiagnosticBreadcrumb] = [],
        logLevel: String = "info",
        levelLocked: Bool = false
    ) {
        self.latestErrorId = latestErrorId
        self.errorCount = errorCount
        self.breadcrumbCount = breadcrumbCount
        self.maxErrors = maxErrors
        self.maxBreadcrumbs = maxBreadcrumbs
        self.errors = errors
        self.breadcrumbs = breadcrumbs
        self.logLevel = logLevel
        self.levelLocked = levelLocked
    }

    public init(payload: [String: Any]) {
        latestErrorId = dpString(payload["latestErrorId"])
        let parsedErrors = (payload["errors"] as? [Any] ?? []).enumerated().map {
            DiagnosticErrorEntry(raw: $0.element, index: $0.offset)
        }
        let parsedBreadcrumbs = (payload["breadcrumbs"] as? [Any] ?? []).enumerated().map {
            DiagnosticBreadcrumb(raw: $0.element, index: $0.offset)
        }
        errors = parsedErrors
        breadcrumbs = parsedBreadcrumbs
        errorCount = payload["errorCount"] != nil ? dpInt(payload["errorCount"]) : parsedErrors.count
        breadcrumbCount = payload["breadcrumbCount"] != nil ? dpInt(payload["breadcrumbCount"]) : parsedBreadcrumbs.count
        maxErrors = dpInt(payload["maxErrors"])
        maxBreadcrumbs = dpInt(payload["maxBreadcrumbs"])
        let level = dpString(payload["logLevel"])
        logLevel = level.isEmpty ? "info" : level
        levelLocked = dpBool(payload["levelLocked"])
    }
}

public struct DiagnosticBundlePreview: Sendable {
    public let text: String
    public let latestErrorId: String
    public let privacyNotice: String
    public let generatedAt: String

    public init(text: String = "", latestErrorId: String = "", privacyNotice: String = "", generatedAt: String = "") {
        self.text = text
        self.latestErrorId = latestErrorId
        self.privacyNotice = privacyNotice
        self.generatedAt = generatedAt
    }

    public init(payload: [String: Any]) {
        text = dpString(payload["text"])
        latestErrorId = dpString(payload["latestErrorId"])
        privacyNotice = dpString(payload["privacyNotice"])
        generatedAt = dpString(payload["generatedAt"])
    }
}

public struct DiagnosticExportResult: Sendable {
    public let success: Bool
    public let wasCancelled: Bool
    public let privateFallbackUsed: Bool
    public let displayName: String
    public let filePath: String
    public let errorMessage: String
    public let latestErrorId: String

    public init(payload: [String: Any]) {
        success = dpBool(payload["success"])
        wasCancelled = dpBool(payload["wasCancelled"])
        privateFallbackUsed = dpBool(payload["privateFallbackUsed"])
        displayName = dpString(payload["displayName"])
        filePath = dpString(payload["filePath"])
        errorMessage = dpString(payload["errorMessage"])
        latestErrorId = dpString(payload["latestErrorId"])
    }
}

// MARK: - 应用锁与 MFA 状态

public struct AppLockStateSnapshot: Sendable {
    public let enabled: Bool
    public let lockOnAppOpen: Bool
    public let lockOnProtectedModule: Bool
    public let relockAfterMinutes: Int
    public let protectedModuleIds: Set<String>
    public let supported: Bool
    public let reason: String
    public let unlocked: Bool

    public init(
        enabled: Bool = false,
        lockOnAppOpen: Bool = true,
        lockOnProtectedModule: Bool = true,
        relockAfterMinutes: Int = 5,
        protectedModuleIds: Set<String> = [],
        supported: Bool = true,
        reason: String = "",
        unlocked: Bool = false
    ) {
        self.enabled = enabled
        self.lockOnAppOpen = lockOnAppOpen
        self.lockOnProtectedModule = lockOnProtectedModule
        self.relockAfterMinutes = relockAfterMinutes
        self.protectedModuleIds = protectedModuleIds
        self.supported = supported
        self.reason = reason
        self.unlocked = unlocked
    }

    public init(payload: [String: Any]) {
        enabled = dpBool(payload["enabled"])
        lockOnAppOpen = dpBool(payload["lockOnAppOpen"], default: true)
        lockOnProtectedModule = dpBool(payload["lockOnProtectedModule"], default: true)
        relockAfterMinutes = dpInt(payload["relockAfterMinutes"], default: 5)
        let ids = (payload["protectedModuleIds"] as? [Any])?.map(dpString).filter { !$0.isEmpty } ?? []
        protectedModuleIds = Set(ids)
        supported = dpBool(payload["supported"], default: true)
        reason = dpString(payload["reason"])
        unlocked = dpBool(payload["unlocked"])
    }
}

public struct MfaStatusSnapshot: Sendable {
    public let success: Bool
    public let serverId: String
    public let requiresSessionLogin: Bool
    public let mfaEnabled: Bool
    public let mfaInterval: Int
    public let userName: String
    public let error: String

    public init(
        success: Bool = false,
        serverId: String = "",
        requiresSessionLogin: Bool = false,
        mfaEnabled: Bool = false,
        mfaInterval: Int = 0,
        userName: String = "",
        error: String = ""
    ) {
        self.success = success
        self.serverId = serverId
        self.requiresSessionLogin = requiresSessionLogin
        self.mfaEnabled = mfaEnabled
        self.mfaInterval = mfaInterval
        self.userName = userName
        self.error = error
    }

    public init(payload: [String: Any]) {
        success = dpBool(payload["success"])
        serverId = dpString(payload["serverId"])
        requiresSessionLogin = dpBool(payload["requiresSessionLogin"])
        mfaEnabled = dpBool(payload["mfaEnabled"])
        mfaInterval = dpInt(payload["mfaInterval"])
        userName = dpString(payload["userName"])
        error = dpString(payload["error"])
    }
}

// MARK: - 应用更新检查

public struct AppUpdateCheckSnapshot: Sendable {
    public let updateAvailable: Bool
    public let currentVersion: String
    public let latestVersion: String
    public let releaseUrl: String
    public let releaseNotes: String
    public let error: String

    public init(
        updateAvailable: Bool = false,
        currentVersion: String = "",
        latestVersion: String = "",
        releaseUrl: String = "",
        releaseNotes: String = "",
        error: String = ""
    ) {
        self.updateAvailable = updateAvailable
        self.currentVersion = currentVersion
        self.latestVersion = latestVersion
        self.releaseUrl = releaseUrl
        self.releaseNotes = releaseNotes
        self.error = error
    }

    public init(payload: [String: Any]) {
        updateAvailable = dpBool(payload["updateAvailable"])
        currentVersion = dpString(payload["currentVersion"])
        latestVersion = dpString(payload["latestVersion"])
        releaseUrl = dpString(payload["releaseUrl"])
        releaseNotes = dpString(payload["releaseNotes"] ?? payload["body"])
        error = dpString(payload["error"])
    }
}

// MARK: - API 连通性探测

public struct ApiProbeResult: Sendable {
    public let success: Bool
    public let error: String
    public let operatingSystem: String
    public let responseTimeMs: Int

    public init(success: Bool = false, error: String = "", operatingSystem: String = "", responseTimeMs: Int = 0) {
        self.success = success
        self.error = error
        self.operatingSystem = operatingSystem
        self.responseTimeMs = responseTimeMs
    }

    public init(payload: [String: Any]) {
        success = dpBool(payload["success"])
        error = dpString(payload["error"])
        operatingSystem = dpString(payload["operatingSystem"])
        responseTimeMs = dpInt(payload["responseTimeMs"])
    }
}
