import Combine
import Foundation

// MARK: - 存储透明化 Store

@MainActor
public final class StorageTransparencyStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var summary = StorageTransparencySummary()
    @Published public private(set) var memoryStats = MemoryCacheLiveStats()
    @Published public private(set) var lastClearedTempBytes: Int64?
    @Published public private(set) var isLoading = false
    @Published public private(set) var isMutating = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getStorageTransparencySummary", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            summary = StorageTransparencySummary(payload: payload)
            if let memoryPartition = summary.partitions.first(where: { $0.id.lowercased().contains("memory") || $0.id.lowercased().contains("cache") && !$0.id.lowercased().contains("temp") }) {
                let parsed = MemoryCacheLiveStats(details: memoryPartition.details)
                if !parsed.isEmpty {
                    memoryStats = parsed
                }
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func clearMemoryQueryCache(resetStats: Bool = false) async -> Bool {
        isMutating = true
        defer { isMutating = false }
        do {
            let raw = try await channel.invoke("clearMemoryQueryCache", arguments: ["resetStats": resetStats])
            let payload = raw as? [String: Any] ?? [:]
            guard dpBool(payload["success"]) else {
                errorMessage = dpString(payload["error"])
                return false
            }
            if let statsPayload = payload["stats"] as? [String: Any] {
                memoryStats = MemoryCacheLiveStats(payload: statsPayload)
            }
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func clearDiagnosticLogs(clearMemoryRing: Bool = true) async -> Bool {
        isMutating = true
        defer { isMutating = false }
        do {
            let raw = try await channel.invoke("clearDiagnosticLogs", arguments: ["clearMemoryRing": clearMemoryRing])
            let payload = raw as? [String: Any] ?? [:]
            guard dpBool(payload["success"]) else {
                errorMessage = dpString(payload["error"])
                return false
            }
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func clearTempCache() async -> Int64? {
        isMutating = true
        defer { isMutating = false }
        do {
            let raw = try await channel.invoke("clearTempCache", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            guard dpBool(payload["success"]) else {
                errorMessage = dpString(payload["error"])
                return nil
            }
            let cleared = dpInt64(payload["clearedBytes"])
            lastClearedTempBytes = cleared
            await load()
            return cleared
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}

// MARK: - 脱敏故障诊断 Store

@MainActor
public final class SanitizedDiagnosticsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var summary = DiagnosticSummary()
    @Published public private(set) var preview = DiagnosticBundlePreview()
    @Published public private(set) var lastExport: DiagnosticExportResult?
    @Published public private(set) var isLoading = false
    @Published public private(set) var isPreviewLoading = false
    @Published public private(set) var isExporting = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load(format: DiagnosticBundleFormat = .humanReadable, maxLogLines: Int = 200) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getDiagnosticSummary", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            summary = DiagnosticSummary(payload: payload)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        await refreshPreview(format: format, maxLogLines: maxLogLines)
    }

    public func refreshPreview(format: DiagnosticBundleFormat = .humanReadable, maxLogLines: Int = 200) async {
        isPreviewLoading = true
        defer { isPreviewLoading = false }
        do {
            let raw = try await channel.invoke(
                "previewSanitizedDiagnosticBundle",
                arguments: [
                    "maxLogLines": maxLogLines,
                    "format": format.rawValue,
                ]
            )
            let payload = raw as? [String: Any] ?? [:]
            preview = DiagnosticBundlePreview(payload: payload)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func exportBundle(format: DiagnosticBundleFormat = .humanReadable, maxLogLines: Int = 200) async -> DiagnosticExportResult? {
        isExporting = true
        defer { isExporting = false }
        do {
            let raw = try await channel.invoke(
                "exportSanitizedDiagnosticBundle",
                arguments: [
                    "maxLogLines": maxLogLines,
                    "format": format.rawValue,
                ]
            )
            let payload = raw as? [String: Any] ?? [:]
            let result = DiagnosticExportResult(payload: payload)
            lastExport = result
            if !result.success && !result.wasCancelled && !result.errorMessage.isEmpty {
                errorMessage = result.errorMessage
            } else {
                errorMessage = nil
            }
            return result
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    public func clearDiagnosticLogs(clearMemoryRing: Bool = true) async -> Bool {
        do {
            let raw = try await channel.invoke("clearDiagnosticLogs", arguments: ["clearMemoryRing": clearMemoryRing])
            let payload = raw as? [String: Any] ?? [:]
            guard dpBool(payload["success"]) else {
                errorMessage = dpString(payload["error"])
                return false
            }
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 应用锁与 MFA 聚合 Store

@MainActor
public final class AppLockAndMfaStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var lockState = AppLockStateSnapshot()
    @Published public private(set) var mfaStatus = MfaStatusSnapshot()
    @Published public private(set) var isLoading = false
    @Published public private(set) var isUpdating = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load(serverId: String? = nil) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let lockRaw = try await channel.invoke("getAppLockState", arguments: nil)
            if let lockPayload = lockRaw as? [String: Any] {
                lockState = AppLockStateSnapshot(payload: lockPayload)
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        await refreshMfaStatus(serverId: serverId)
    }

    public func refreshMfaStatus(serverId: String? = nil) async {
        do {
            var args: [String: Any] = [:]
            if let serverId, !serverId.isEmpty {
                args["serverId"] = serverId
            }
            let raw = try await channel.invoke("getMfaStatus", arguments: args)
            if let payload = raw as? [String: Any] {
                mfaStatus = MfaStatusSnapshot(payload: payload)
            }
        } catch {
            mfaStatus = MfaStatusSnapshot(success: false, error: error.localizedDescription)
        }
    }

    public func updateLockSettings(_ updates: [String: Any]) async -> Bool {
        isUpdating = true
        defer { isUpdating = false }
        do {
            let raw = try await channel.invoke("updateAppLockSettings", arguments: updates)
            let payload = raw as? [String: Any] ?? [:]
            if dpBool(payload["success"]) {
                if let statePayload = payload["state"] as? [String: Any] {
                    lockState = AppLockStateSnapshot(payload: statePayload)
                } else {
                    let reloaded = try await channel.invoke("getAppLockState", arguments: nil)
                    if let lockPayload = reloaded as? [String: Any] {
                        lockState = AppLockStateSnapshot(payload: lockPayload)
                    }
                }
                errorMessage = nil
                return true
            }
            let err = dpString(payload["error"])
            errorMessage = err.isEmpty ? nil : err
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 应用更新检查 Store

@MainActor
public final class AppUpdateCheckStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var state: AppUpdateCheckSnapshot?
    @Published public private(set) var isChecking = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func check() async {
        isChecking = true
        defer { isChecking = false }
        do {
            let raw = try await channel.invoke("checkAppUpdate", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            let parsed = AppUpdateCheckSnapshot(payload: payload)
            state = parsed
            errorMessage = parsed.error.isEmpty ? nil : parsed.error
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - API 连通性探测 Store

@MainActor
public final class ApiProbeStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var result: ApiProbeResult?
    @Published public private(set) var isProbing = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func probe(
        serverId: String? = nil,
        url: String? = nil,
        apiKey: String? = nil,
        panelType: String? = nil,
        allowInsecureTls: Bool = false
    ) async {
        isProbing = true
        defer { isProbing = false }
        var args: [String: Any] = ["allowInsecureTls": allowInsecureTls]
        if let serverId, !serverId.trimmingCharacters(in: .whitespaces).isEmpty {
            args["serverId"] = serverId.trimmingCharacters(in: .whitespaces)
        }
        if let url, !url.trimmingCharacters(in: .whitespaces).isEmpty {
            args["url"] = url.trimmingCharacters(in: .whitespaces)
        }
        if let apiKey, !apiKey.trimmingCharacters(in: .whitespaces).isEmpty {
            args["apiKey"] = apiKey.trimmingCharacters(in: .whitespaces)
        }
        if let panelType, !panelType.trimmingCharacters(in: .whitespaces).isEmpty {
            args["panelType"] = panelType.trimmingCharacters(in: .whitespaces)
        }
        do {
            let raw = try await channel.invoke("probePanelApi", arguments: args)
            let payload = raw as? [String: Any] ?? [:]
            let parsed = ApiProbeResult(payload: payload)
            result = parsed
            errorMessage = parsed.error.isEmpty ? nil : parsed.error
        } catch {
            result = nil
            errorMessage = error.localizedDescription
        }
    }
}
