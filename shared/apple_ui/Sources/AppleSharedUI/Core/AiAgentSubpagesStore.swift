import Combine
import Foundation

// MARK: - 共享负载解析辅助

private func aiSubpageDictArray(_ raw: Any?) -> [[String: Any]] {
    if let dicts = raw as? [[String: Any]] {
        return dicts
    }
    if let array = raw as? [Any] {
        return array.compactMap { $0 as? [String: Any] }
    }
    return []
}

private func aiSubpageWriteError(from raw: Any?, requireExplicitSuccess: Bool) -> String? {
    if let payload = raw as? [String: Any] {
        if let _ = payload["success"] {
            if !dpBool(payload["success"]) {
                let message = dpString(payload["error"])
                return message.isEmpty ? "Operation failed" : message
            }
            return nil
        }
        if requireExplicitSuccess {
            let message = dpString(payload["error"])
            return message.isEmpty ? "Operation failed" : message
        }
        return nil
    }
    return requireExplicitSuccess ? "Operation failed" : nil
}

// MARK: - AI 智能体子页模型

public struct NativeAgentChannelItem: Identifiable, Hashable, Sendable {
    public var id: String { type }
    public let type: String
    public let enabled: Bool
    public let dmPolicy: String
    public let accountId: String
    public let unavailable: Bool
    public let error: String

    public init(
        type: String,
        enabled: Bool = false,
        dmPolicy: String = "",
        accountId: String = "",
        unavailable: Bool = false,
        error: String = ""
    ) {
        self.type = type
        self.enabled = enabled
        self.dmPolicy = dmPolicy
        self.accountId = accountId
        self.unavailable = unavailable
        self.error = error
    }

    public init?(payload: [String: Any]) {
        let type = dpString(payload["type"])
        guard !type.isEmpty else { return nil }
        self.type = type
        self.enabled = dpBool(payload["enabled"])
        self.dmPolicy = dpString(payload["dmPolicy"])
        self.accountId = dpString(payload["accountId"])
        self.unavailable = dpBool(payload["unavailable"])
        self.error = dpString(payload["error"])
    }
}

public struct NativeAgentExtensionItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let version: String
    public let description: String
    public let source: String
    public let slug: String
    public let packageName: String
    public let enabled: Bool
    public let uninstallable: Bool

    public init(
        id: String,
        name: String,
        version: String = "",
        description: String = "",
        source: String = "",
        slug: String = "",
        packageName: String = "",
        enabled: Bool = false,
        uninstallable: Bool = false
    ) {
        self.id = id
        self.name = name
        self.version = version
        self.description = description
        self.source = source
        self.slug = slug
        self.packageName = packageName
        self.enabled = enabled
        self.uninstallable = uninstallable
    }

    /// 技能返回 `disabled` 字段（true 表示停用），插件返回 `enabled` 字段（true 表示启用）。
    public init?(payload: [String: Any], pluginsMode: Bool) {
        let rawId = dpString(payload["id"])
        let fallbackPluginId = rawId.isEmpty ? dpString(payload["pluginId"]) : rawId
        let slug = dpString(payload["slug"])
        let rawPackage = dpString(payload["package"])
        let packageName = rawPackage.isEmpty ? dpString(payload["packageName"]) : rawPackage
        let rawName = dpString(payload["name"])
        let resolvedName: String
        if !rawName.isEmpty {
            resolvedName = rawName
        } else if !packageName.isEmpty {
            resolvedName = packageName
        } else if !slug.isEmpty {
            resolvedName = slug
        } else {
            resolvedName = fallbackPluginId
        }

        let resolvedId: String
        if pluginsMode {
            if !fallbackPluginId.isEmpty {
                resolvedId = fallbackPluginId
            } else if !packageName.isEmpty {
                resolvedId = packageName
            } else {
                resolvedId = resolvedName
            }
        } else {
            if !fallbackPluginId.isEmpty {
                resolvedId = fallbackPluginId
            } else if !slug.isEmpty {
                resolvedId = slug
            } else {
                resolvedId = resolvedName
            }
        }
        guard !resolvedId.isEmpty else { return nil }

        let rawDescription = dpString(payload["description"])
        let rawSource = dpString(payload["source"])

        self.id = resolvedId
        self.name = resolvedName
        self.version = dpString(payload["version"])
        self.description = rawDescription.isEmpty ? dpString(payload["summary"]) : rawDescription
        self.source = rawSource.isEmpty ? dpString(payload["origin"]) : rawSource
        self.slug = slug
        self.packageName = packageName
        self.enabled = pluginsMode ? dpBool(payload["enabled"]) : !dpBool(payload["disabled"])
        self.uninstallable = dpBool(payload["uninstallable"])
    }
}

public struct NativeAgentExtensionActionOutcome: Equatable, Sendable {
    public let succeeded: Bool
    public let taskId: String?

    public init(succeeded: Bool, taskId: String? = nil) {
        self.succeeded = succeeded
        self.taskId = taskId
    }
}

public struct NativeHermesSessionItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let model: String
    public let source: String
    public let lastActive: String
    public let updatedAt: String
    public let messageCount: Int

    public init(
        id: String,
        title: String = "",
        model: String = "",
        source: String = "",
        lastActive: String = "",
        updatedAt: String = "",
        messageCount: Int = 0
    ) {
        self.id = id
        self.title = title
        self.model = model
        self.source = source
        self.lastActive = lastActive
        self.updatedAt = updatedAt
        self.messageCount = messageCount
    }

    public init?(payload: [String: Any]) {
        let id = dpString(payload["id"])
        guard !id.isEmpty else { return nil }
        self.id = id
        self.title = dpString(payload["title"])
        self.model = dpString(payload["model"])
        self.source = dpString(payload["source"])
        self.lastActive = dpString(payload["lastActive"])
        self.updatedAt = dpString(payload["updatedAt"])
        self.messageCount = dpInt(payload["messageCount"])
    }
}

public struct NativeAiAgentSummary: Identifiable, Hashable, Sendable {
    public let id: Int
    public let name: String
    public let agentType: String
    public let status: String
    public let appVersion: String
    public let providerName: String
    public let model: String

    public init(
        id: Int,
        name: String = "",
        agentType: String = "",
        status: String = "",
        appVersion: String = "",
        providerName: String = "",
        model: String = ""
    ) {
        self.id = id
        self.name = name
        self.agentType = agentType
        self.status = status
        self.appVersion = appVersion
        self.providerName = providerName
        self.model = model
    }

    public init?(payload: [String: Any]) {
        let id = dpInt(payload["id"])
        guard id > 0 else { return nil }
        self.id = id
        self.name = dpString(payload["name"])
        self.agentType = dpString(payload["agentType"])
        self.status = dpString(payload["status"])
        self.appVersion = dpString(payload["appVersion"])
        let rawProviderName = dpString(payload["providerName"])
        self.providerName = rawProviderName.isEmpty ? dpString(payload["provider"]) : rawProviderName
        self.model = dpString(payload["model"])
    }
}

// MARK: - 智能体渠道配置 Store

@MainActor
public final class AiAgentChannelsStore: ObservableObject {
    private let channel: any DataChannel

    @Published public private(set) var channels: [NativeAgentChannelItem] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isWorking = false
    @Published public var errorMessage: String?

    public let agentId: Int
    public let agentType: String

    public init(channel: any DataChannel, agentId: Int, agentType: String = "") {
        self.channel = channel
        self.agentId = agentId
        self.agentType = agentType
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        var args: [String: Any] = ["agentId": agentId]
        let trimmedType = agentType.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedType.isEmpty {
            args["agentType"] = trimmedType
        }
        do {
            let raw = try await channel.invoke(
                "harmonyCompute/getNativeAgentChannels",
                arguments: args
            )
            channels = aiSubpageDictArray(raw).compactMap(NativeAgentChannelItem.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func approvePairing(
        channelType: String,
        code: String,
        accountId: String? = nil
    ) async -> Bool {
        let trimmedType = channelType.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedType.isEmpty, !trimmedCode.isEmpty else {
            return false
        }
        isWorking = true
        defer { isWorking = false }

        var args: [String: Any] = [
            "agentId": agentId,
            "channelType": trimmedType,
            "code": trimmedCode,
        ]
        if let accountId {
            let trimmedAccountId = accountId.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedAccountId.isEmpty {
                args["accountId"] = trimmedAccountId
            }
        }

        do {
            let raw = try await channel.invoke(
                "harmonyCompute/approveNativeAgentChannelPairing",
                arguments: args
            )
            if let error = aiSubpageWriteError(from: raw, requireExplicitSuccess: false) {
                errorMessage = error
                return false
            }
            errorMessage = nil
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 智能体插件与技能 Store

@MainActor
public final class AiAgentExtensionsStore: ObservableObject {
    private let channel: any DataChannel

    @Published public private(set) var installed: [NativeAgentExtensionItem] = []
    @Published public private(set) var market: [NativeAgentExtensionItem] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isWorking = false
    @Published public var errorMessage: String?

    public let agentId: Int
    public let agentType: String
    public let pluginsMode: Bool

    public var skillSources: [String] {
        agentType.lowercased().contains("hermes")
            ? ["official", "skills-sh"]
            : ["clawhub-global", "clawhub-cn", "skillhub"]
    }

    public init(
        channel: any DataChannel,
        agentId: Int,
        agentType: String,
        pluginsMode: Bool
    ) {
        self.channel = channel
        self.agentId = agentId
        self.agentType = agentType
        self.pluginsMode = pluginsMode
    }

    public func loadInstalled() async {
        isLoading = true
        defer { isLoading = false }
        let method = pluginsMode ? "getNativeAgentPlugins" : "getNativeAgentSkills"
        do {
            let raw = try await channel.invoke(method, arguments: ["agentId": agentId])
            installed = aiSubpageDictArray(raw).compactMap {
                NativeAgentExtensionItem(payload: $0, pluginsMode: pluginsMode)
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func searchMarket(keyword: String, source: String = "") async {
        let trimmedKeyword = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKeyword.isEmpty else {
            market = []
            errorMessage = nil
            return
        }
        isLoading = true
        defer { isLoading = false }

        let method = pluginsMode ? "searchNativeAgentPlugins" : "searchNativeAgentSkills"
        var args: [String: Any] = [
            "agentId": agentId,
            "keyword": trimmedKeyword,
        ]
        if pluginsMode {
            args["limit"] = 20
        } else {
            let trimmedSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
            args["source"] = trimmedSource.isEmpty ? (skillSources.first ?? "official") : trimmedSource
        }

        do {
            let raw = try await channel.invoke(method, arguments: args)
            market = aiSubpageDictArray(raw).compactMap {
                NativeAgentExtensionItem(payload: $0, pluginsMode: pluginsMode)
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func install(item: NativeAgentExtensionItem, fallbackSource: String = "") async -> Bool {
        await installWithTask(item: item, fallbackSource: fallbackSource).succeeded
    }

    /// 触发插件或技能后台安装任务并返回关联的 taskID，由界面展示实时任务日志直至终态。
    public func installWithTask(
        item: NativeAgentExtensionItem,
        fallbackSource: String = ""
    ) async -> NativeAgentExtensionActionOutcome {
        isWorking = true
        defer { isWorking = false }

        let taskId = UUID().uuidString
        let method: String
        var args: [String: Any] = [
            "agentId": agentId,
            "taskID": taskId,
        ]
        if pluginsMode {
            method = "installNativeAgentPlugin"
            let packageName = !item.packageName.isEmpty
                ? item.packageName
                : (!item.name.isEmpty ? item.name : item.id)
            args["package"] = packageName
            args["version"] = item.version
        } else {
            method = "installNativeAgentSkill"
            let trimmedFallback = fallbackSource.trimmingCharacters(in: .whitespacesAndNewlines)
            let resolvedSource: String
            if !item.source.isEmpty {
                resolvedSource = item.source
            } else if !trimmedFallback.isEmpty {
                resolvedSource = trimmedFallback
            } else {
                resolvedSource = skillSources.first ?? "official"
            }
            let resolvedSlug = !item.slug.isEmpty
                ? item.slug
                : (!item.name.isEmpty ? item.name : item.id)
            args["source"] = resolvedSource
            args["slug"] = resolvedSlug
        }

        do {
            let raw = try await channel.invoke(method, arguments: args)
            if let error = aiSubpageWriteError(from: raw, requireExplicitSuccess: false) {
                errorMessage = error
                return NativeAgentExtensionActionOutcome(succeeded: false)
            }
            errorMessage = nil
            return NativeAgentExtensionActionOutcome(succeeded: true, taskId: taskId)
        } catch {
            errorMessage = error.localizedDescription
            return NativeAgentExtensionActionOutcome(succeeded: false)
        }
    }

    public func toggleOrOperate(item: NativeAgentExtensionItem, action: String) async -> Bool {
        await operateWithTask(item: item, action: action).succeeded
    }

    /// 执行插件异步操作（返回 taskID）或技能同步启停/卸载（taskId 为 nil）。
    public func operateWithTask(
        item: NativeAgentExtensionItem,
        action: String
    ) async -> NativeAgentExtensionActionOutcome {
        let normalizedAction = action.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedAction.isEmpty else {
            return NativeAgentExtensionActionOutcome(succeeded: false)
        }
        isWorking = true
        defer { isWorking = false }

        let method: String
        let args: [String: Any]
        let asyncTaskId: String?
        if pluginsMode {
            let taskId = UUID().uuidString
            asyncTaskId = taskId
            method = "operateNativeAgentPlugin"
            args = [
                "agentId": agentId,
                "pluginId": item.id,
                "operate": normalizedAction,
                "taskID": taskId,
            ]
        } else {
            asyncTaskId = nil
            switch normalizedAction {
            case "enable", "disable":
                method = "toggleNativeAgentSkill"
                args = [
                    "agentId": agentId,
                    "name": item.name,
                    "enabled": normalizedAction == "enable",
                ]
            case "uninstall":
                method = "uninstallNativeAgentSkill"
                args = [
                    "agentId": agentId,
                    "name": item.name,
                ]
            default:
                errorMessage = "Unsupported skill action: \(normalizedAction)"
                return NativeAgentExtensionActionOutcome(succeeded: false)
            }
        }

        do {
            let raw = try await channel.invoke(method, arguments: args)
            if let error = aiSubpageWriteError(from: raw, requireExplicitSuccess: false) {
                errorMessage = error
                return NativeAgentExtensionActionOutcome(succeeded: false)
            }
            errorMessage = nil
            if asyncTaskId == nil {
                await loadInstalled()
            }
            return NativeAgentExtensionActionOutcome(succeeded: true, taskId: asyncTaskId)
        } catch {
            errorMessage = error.localizedDescription
            return NativeAgentExtensionActionOutcome(succeeded: false)
        }
    }
}

// MARK: - Hermes 聊天会话 Store

@MainActor
public final class AiHermesSessionsStore: ObservableObject {
    private let channel: any DataChannel

    @Published public private(set) var sessions: [NativeHermesSessionItem] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isWorking = false
    @Published public var errorMessage: String?

    public let agentId: Int

    public init(channel: any DataChannel, agentId: Int) {
        self.channel = channel
        self.agentId = agentId
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "harmonyCompute/getNativeHermesSessions",
                arguments: ["agentId": agentId]
            )
            sessions = aiSubpageDictArray(raw).compactMap(NativeHermesSessionItem.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func rename(id: String, title: String) async -> Bool {
        let trimmedId = id.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedId.isEmpty, !trimmedTitle.isEmpty else {
            return false
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let raw = try await channel.invoke(
                "harmonyCompute/renameNativeHermesSession",
                arguments: [
                    "agentId": agentId,
                    "id": trimmedId,
                    "title": trimmedTitle,
                ]
            )
            if let error = aiSubpageWriteError(from: raw, requireExplicitSuccess: false) {
                errorMessage = error
                return false
            }
            errorMessage = nil
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func delete(id: String) async -> Bool {
        let trimmedId = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedId.isEmpty else {
            return false
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let raw = try await channel.invoke(
                "harmonyCompute/deleteNativeHermesSession",
                arguments: [
                    "agentId": agentId,
                    "id": trimmedId,
                ]
            )
            if let error = aiSubpageWriteError(from: raw, requireExplicitSuccess: false) {
                errorMessage = error
                return false
            }
            errorMessage = nil
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 智能体实例工作区 Store

@MainActor
public final class AiAgentsWorkspaceStore: ObservableObject {
    private let channel: any DataChannel

    @Published public private(set) var agents: [NativeAiAgentSummary] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isWorking = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "pageAgentsNative",
                arguments: ["page": 1, "pageSize": 100]
            )
            let items: [[String: Any]]
            if let payload = raw as? [String: Any] {
                items = aiSubpageDictArray(payload["items"])
            } else {
                items = aiSubpageDictArray(raw)
            }
            agents = items.compactMap(NativeAiAgentSummary.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func deleteAgent(id: Int, forceDelete: Bool = false) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        do {
            let raw = try await channel.invoke(
                "deleteAgentNative",
                arguments: [
                    "id": id,
                    "forceDelete": forceDelete,
                ]
            )
            if let error = aiSubpageWriteError(from: raw, requireExplicitSuccess: true) {
                errorMessage = error
                return false
            }
            errorMessage = nil
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
