import Combine
import Foundation

// MARK: - 共享写入结果检查

private func v261RequireSuccess(_ raw: Any?, fallback: String) throws -> [String: Any] {
    let payload = raw as? [String: Any] ?? [:]
    guard payload["success"] as? Bool == true else {
        throw OperationsActionError.failed(payload["error"] as? String ?? fallback)
    }
    return payload
}

// MARK: - 主机网络拓扑 Store

@MainActor
public final class HostNetworkStore: ObservableObject {
    public static let maxBatchCheckRoutes = 16

    private let channel: any DataChannel
    @Published public private(set) var overview = HostNetworkOverview()
    @Published public private(set) var routeCheckResults: [String: HostNetworkRouteCheckResult] = [:]
    @Published public private(set) var isLoading = false
    @Published public private(set) var isMutating = false
    @Published public private(set) var isChecking = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getHostNetworkOverview", arguments: [:])
            let payload = raw as? [String: Any] ?? [:]
            overview = HostNetworkOverview(payload: payload)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func addAddress(
        interface: String,
        address: String,
        confirmation: String,
        previousAddress: String? = nil,
        failureFallback: String
    ) async -> Bool {
        var args: [String: Any] = [
            "interface": interface,
            "address": address,
            "confirmation": confirmation,
        ]
        if let previousAddress, !previousAddress.isEmpty {
            args["previousAddress"] = previousAddress
        }
        return await mutate("addHostNetworkAddress", arguments: args, fallback: failureFallback)
    }

    public func deleteAddress(
        interface: String,
        address: String,
        confirmation: String,
        previousAddress: String? = nil,
        failureFallback: String
    ) async -> Bool {
        var args: [String: Any] = [
            "interface": interface,
            "address": address,
            "confirmation": confirmation,
        ]
        if let previousAddress, !previousAddress.isEmpty {
            args["previousAddress"] = previousAddress
        }
        return await mutate("deleteHostNetworkAddress", arguments: args, fallback: failureFallback)
    }

    public func addRoute(
        route: HostNetworkRoute,
        confirmation: String,
        previous: HostNetworkRoute? = nil,
        failureFallback: String
    ) async -> Bool {
        var args: [String: Any] = [
            "route": route.toPayload(),
            "confirmation": confirmation,
        ]
        if let previous {
            args["previous"] = previous.toPayload()
        }
        return await mutate("addHostNetworkRoute", arguments: args, fallback: failureFallback)
    }

    public func deleteRoute(
        route: HostNetworkRoute,
        confirmation: String,
        previous: HostNetworkRoute? = nil,
        failureFallback: String
    ) async -> Bool {
        var args: [String: Any] = [
            "route": route.toPayload(),
            "confirmation": confirmation,
        ]
        if let previous {
            args["previous"] = previous.toPayload()
        }
        return await mutate("deleteHostNetworkRoute", arguments: args, fallback: failureFallback)
    }

    public func checkRoute(_ route: HostNetworkRoute, failureFallback: String) async -> HostNetworkRouteCheckResult? {
        isChecking = true
        defer { isChecking = false }
        do {
            let raw = try await channel.invoke("checkHostNetworkRoute", arguments: route.toPayload())
            let payload = try v261RequireSuccess(raw, fallback: failureFallback)
            let result = HostNetworkRouteCheckResult(payload: payload)
            routeCheckResults[route.id] = result
            errorMessage = nil
            return result
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    public func batchCheckRoutes(_ routes: [HostNetworkRoute], failureFallback: String) async -> Bool {
        let slice = Array(routes.prefix(Self.maxBatchCheckRoutes))
        guard !slice.isEmpty else { return false }
        isChecking = true
        defer { isChecking = false }
        do {
            let raw = try await channel.invoke(
                "batchCheckHostNetworkRoutes",
                arguments: ["routes": slice.map { $0.toPayload() }]
            )
            let payload = try v261RequireSuccess(raw, fallback: failureFallback)
            let items = (payload["items"] as? [[String: Any]] ?? [])
                .map(HostNetworkRouteCheckResult.init(payload:))
            for (route, item) in zip(slice, items) {
                routeCheckResults[route.id] = item
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func mutate(_ method: String, arguments: [String: Any], fallback: String) async -> Bool {
        isMutating = true
        defer { isMutating = false }
        do {
            let raw = try await channel.invoke(method, arguments: arguments)
            _ = try v261RequireSuccess(raw, fallback: fallback)
            await load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - PostgreSQL 用户与 MySQL 密码检测 Store

@MainActor
public final class DatabaseUsersV261Store: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var pgUsers: [PostgresqlUserRow] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isMutating = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func loadPostgresqlUsers(database: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getPostgresqlUsers", arguments: ["database": database])
            pgUsers = (raw as? [[String: Any]] ?? []).compactMap(PostgresqlUserRow.init(payload:))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func createPostgresqlUser(
        database: String,
        username: String,
        password: String,
        description: String = "",
        superUser: Bool = false,
        failureFallback: String
    ) async -> Bool {
        var args: [String: Any] = [
            "database": database,
            "username": username,
            "password": password,
            "superUser": superUser,
        ]
        if !description.isEmpty { args["description"] = description }
        return await mutate("createPostgresqlUser", database: database, arguments: args, fallback: failureFallback)
    }

    public func updatePostgresqlUser(
        database: String,
        username: String,
        description: String,
        superUser: Bool,
        failureFallback: String
    ) async -> Bool {
        let args: [String: Any] = [
            "database": database,
            "username": username,
            "description": description,
            "superUser": superUser,
        ]
        return await mutate("updatePostgresqlUser", database: database, arguments: args, fallback: failureFallback)
    }

    public func deletePostgresqlUser(
        database: String,
        username: String,
        failureFallback: String
    ) async -> Bool {
        await mutate(
            "deletePostgresqlUser",
            database: database,
            arguments: ["database": database, "username": username],
            fallback: failureFallback
        )
    }

    public func checkPostgresqlPassword(
        database: String,
        username: String,
        failureFallback: String
    ) async -> PasswordCheckResult? {
        do {
            let raw = try await channel.invoke(
                "checkPostgresqlUserPassword",
                arguments: ["database": database, "username": username]
            )
            let payload = try v261RequireSuccess(raw, fallback: failureFallback)
            let users = payload["users"] as? [String] ?? []
            errorMessage = nil
            return PasswordCheckResult(users: users)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    public func updatePostgresqlPassword(
        database: String,
        username: String,
        password: String,
        failureFallback: String
    ) async -> Bool {
        await mutate(
            "updatePostgresqlUserPassword",
            database: database,
            arguments: ["database": database, "username": username, "password": password],
            fallback: failureFallback
        )
    }

    public func savePostgresqlPassword(
        database: String,
        username: String,
        password: String,
        failureFallback: String
    ) async -> Bool {
        await mutate(
            "savePostgresqlUserPassword",
            database: database,
            arguments: ["database": database, "username": username, "password": password],
            fallback: failureFallback
        )
    }

    public func grantPostgresqlUser(
        database: String,
        targetDatabase: String,
        username: String,
        failureFallback: String
    ) async -> Bool {
        await mutate(
            "grantPostgresqlUser",
            database: database,
            arguments: ["database": database, "name": targetDatabase, "username": username],
            fallback: failureFallback
        )
    }

    public func revokePostgresqlUser(
        database: String,
        targetDatabase: String,
        username: String,
        failureFallback: String
    ) async -> Bool {
        await mutate(
            "revokePostgresqlUser",
            database: database,
            arguments: ["database": database, "name": targetDatabase, "username": username],
            fallback: failureFallback
        )
    }

    public func checkMysqlPassword(
        database: String,
        username: String,
        host: String,
        newHost: String,
        failureFallback: String
    ) async -> PasswordCheckResult? {
        do {
            let raw = try await channel.invoke(
                "checkMysqlUserPassword",
                arguments: [
                    "database": database,
                    "username": username,
                    "host": host,
                    "newHost": newHost,
                ]
            )
            let payload = try v261RequireSuccess(raw, fallback: failureFallback)
            let users = payload["users"] as? [String] ?? []
            errorMessage = nil
            return PasswordCheckResult(users: users)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    private func mutate(
        _ method: String,
        database: String,
        arguments: [String: Any],
        fallback: String
    ) async -> Bool {
        isMutating = true
        defer { isMutating = false }
        do {
            let raw = try await channel.invoke(method, arguments: arguments)
            _ = try v261RequireSuccess(raw, fallback: fallback)
            await loadPostgresqlUsers(database: database)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 网站 DNS 记录与收藏/排序/批量 PHP Store

@MainActor
public final class WebsiteDnsStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var accounts: [WebsiteDnsAccountOption] = []
    @Published public private(set) var zones: [WebsiteDnsZone] = []
    @Published public private(set) var records: [WebsiteDnsRecord] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var isMutating = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func loadAccounts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getNativeWebsiteSslAccounts", arguments: [:])
            let payload = raw as? [String: Any] ?? [:]
            accounts = (payload["dns"] as? [[String: Any]] ?? [])
                .compactMap(WebsiteDnsAccountOption.init(payload:))
            if let errorText = payload["error"] as? String, !errorText.isEmpty {
                errorMessage = errorText
            } else {
                errorMessage = nil
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func loadZones(accountId: Int) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke("getWebsiteDnsZones", arguments: ["accountId": accountId])
            zones = (raw as? [[String: Any]] ?? []).compactMap(WebsiteDnsZone.init(payload:))
            errorMessage = nil
        } catch {
            zones = []
            errorMessage = error.localizedDescription
        }
    }

    public func loadRecords(accountId: Int, zone: WebsiteDnsZone) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "getWebsiteDnsRecords",
                arguments: ["accountId": accountId, "zoneId": zone.id, "zoneName": zone.name]
            )
            records = (raw as? [[String: Any]] ?? []).compactMap(WebsiteDnsRecord.init(payload:))
            errorMessage = nil
        } catch {
            records = []
            errorMessage = error.localizedDescription
        }
    }

    public func createRecord(
        accountId: Int,
        zone: WebsiteDnsZone,
        name: String,
        type: String,
        value: String,
        ttl: Int,
        priority: Int,
        proxied: Bool,
        remark: String,
        failureFallback: String
    ) async -> Bool {
        var args: [String: Any] = [
            "accountId": accountId,
            "zoneId": zone.id,
            "zoneName": zone.name,
            "name": name,
            "type": type,
            "value": value,
            "ttl": ttl,
            "priority": priority,
            "proxied": proxied,
        ]
        if !remark.isEmpty { args["remark"] = remark }
        return await mutateRecord("createWebsiteDnsRecord", accountId: accountId, zone: zone, arguments: args, fallback: failureFallback)
    }

    public func updateRecord(
        accountId: Int,
        zone: WebsiteDnsZone,
        id: String,
        name: String,
        type: String,
        value: String,
        ttl: Int,
        priority: Int,
        proxied: Bool,
        remark: String,
        failureFallback: String
    ) async -> Bool {
        let args: [String: Any] = [
            "accountId": accountId,
            "zoneId": zone.id,
            "zoneName": zone.name,
            "id": id,
            "name": name,
            "type": type,
            "value": value,
            "ttl": ttl,
            "priority": priority,
            "proxied": proxied,
            "remark": remark,
        ]
        return await mutateRecord("updateWebsiteDnsRecord", accountId: accountId, zone: zone, arguments: args, fallback: failureFallback)
    }

    public func deleteRecord(
        accountId: Int,
        zone: WebsiteDnsZone,
        record: WebsiteDnsRecord,
        failureFallback: String
    ) async -> Bool {
        let args: [String: Any] = [
            "accountId": accountId,
            "zoneId": zone.id,
            "zoneName": zone.name,
            "id": record.id,
            "name": record.name,
            "type": record.type,
        ]
        return await mutateRecord("deleteWebsiteDnsRecord", accountId: accountId, zone: zone, arguments: args, fallback: failureFallback)
    }

    public func toggleWebsiteFavorite(id: Int, favorite: Bool, failureFallback: String) async -> Bool {
        do {
            let raw = try await channel.invoke(
                "toggleWebsiteFavorite",
                arguments: ["id": id, "favorite": favorite]
            )
            _ = try v261RequireSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func updateWebsiteSort(ids: [Int], failureFallback: String) async -> Bool {
        do {
            let raw = try await channel.invoke("updateWebsiteSort", arguments: ["ids": ids])
            _ = try v261RequireSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func batchUpdatePhpVersion(
        ids: [Int],
        runtimeId: Int,
        createIndexFile: Bool,
        failureFallback: String
    ) async -> [WebsitePhpBatchItemResult]? {
        do {
            let raw = try await channel.invoke(
                "batchUpdateWebsitePhpVersion",
                arguments: [
                    "ids": ids,
                    "runtimeID": runtimeId,
                    "createIndexFile": createIndexFile,
                ]
            )
            let payload = try v261RequireSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return (payload["results"] as? [[String: Any]] ?? [])
                .map(WebsitePhpBatchItemResult.init(payload:))
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    private func mutateRecord(
        _ method: String,
        accountId: Int,
        zone: WebsiteDnsZone,
        arguments: [String: Any],
        fallback: String
    ) async -> Bool {
        isMutating = true
        defer { isMutating = false }
        do {
            let raw = try await channel.invoke(method, arguments: arguments)
            _ = try v261RequireSuccess(raw, fallback: fallback)
            await loadRecords(accountId: accountId, zone: zone)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - 2.6.1 增量能力 Store

@MainActor
public final class V261CapabilitiesStore: ObservableObject {
    public static let maxOllamaDescriptionLength = 256

    private let channel: any DataChannel
    @Published public private(set) var hostUsers: [String] = []
    @Published public private(set) var diskDependencies: DiskPartitionDependencies?
    @Published public private(set) var cronjobCapabilities: CronjobCapabilities?
    @Published public private(set) var isWorking = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func loadHostUsers() async {
        do {
            let raw = try await channel.invoke("getHostUsers", arguments: [:])
            hostUsers = (raw as? [Any] ?? []).compactMap { $0 as? String }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func loadDiskDependencies() async {
        do {
            let raw = try await channel.invoke("getDiskPartitionDependencies", arguments: [:])
            let payload = raw as? [String: Any] ?? [:]
            diskDependencies = DiskPartitionDependencies(payload: payload)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func loadCronjobCapabilities() async {
        do {
            let raw = try await channel.invoke("getCronjobCapabilities", arguments: [:])
            let payload = raw as? [String: Any] ?? [:]
            cronjobCapabilities = CronjobCapabilities(payload: payload)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func syncAppStore(taskID: String? = nil, failureFallback: String) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        var args: [String: Any] = [:]
        if let taskID, !taskID.isEmpty {
            args["taskID"] = taskID
        }
        do {
            let raw = try await channel.invoke("syncAppStore", arguments: args)
            _ = try v261RequireSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func resolveFileShareTarget(path: String, failureFallback: String) async -> String? {
        isWorking = true
        defer { isWorking = false }
        do {
            let raw = try await channel.invoke("resolveFileShareTarget", arguments: ["path": path])
            let payload = try v261RequireSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return payload["targetPath"] as? String ?? ""
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    public func updateAiAccountModels(
        accountId: Int,
        models: [AiAccountModelEntry],
        verifyModel: String? = nil,
        failureFallback: String
    ) async -> Bool {
        let validModels = models.filter { !$0.id.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !validModels.isEmpty else {
            errorMessage = failureFallback
            return false
        }
        isWorking = true
        defer { isWorking = false }
        var args: [String: Any] = [
            "accountId": accountId,
            "models": validModels.map { $0.toPayload() },
        ]
        if let verifyModel, !verifyModel.trimmingCharacters(in: .whitespaces).isEmpty {
            args["verifyModel"] = verifyModel.trimmingCharacters(in: .whitespaces)
        }
        do {
            let raw = try await channel.invoke("updateAiAccountModels", arguments: args)
            _ = try v261RequireSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    public func updateOllamaModelDescription(
        id: Int,
        description: String,
        failureFallback: String
    ) async -> Bool {
        guard description.count <= Self.maxOllamaDescriptionLength else {
            errorMessage = failureFallback
            return false
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let raw = try await channel.invoke(
                "updateOllamaModelDescription",
                arguments: ["id": id, "description": description]
            )
            _ = try v261RequireSuccess(raw, fallback: failureFallback)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
