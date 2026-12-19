import Foundation

// MARK: - 通用数值与布尔解析

private func v261Int(_ raw: Any?, default defaultValue: Int = 0) -> Int {
    if let value = raw as? Int { return value }
    if let number = raw as? NSNumber { return number.intValue }
    if let text = raw as? String, let parsed = Int(text) { return parsed }
    return defaultValue
}

private func v261Bool(_ raw: Any?, default defaultValue: Bool = false) -> Bool {
    if let flag = raw as? Bool { return flag }
    if let number = raw as? NSNumber { return number.boolValue }
    return defaultValue
}

private func v261String(_ raw: Any?) -> String {
    if let text = raw as? String { return text }
    if let number = raw as? NSNumber { return number.stringValue }
    return ""
}

// MARK: - 主机网络拓扑

public struct HostNetworkPersistence: Hashable, Sendable {
    public let supported: Bool
    public let os: String
    public let reason: String

    public init(supported: Bool = false, os: String = "", reason: String = "") {
        self.supported = supported
        self.os = os
        self.reason = reason
    }

    public init(payload: [String: Any]) {
        supported = v261Bool(payload["supported"])
        os = v261String(payload["os"])
        reason = v261String(payload["reason"])
    }
}

public struct HostNetworkAddress: Identifiable, Hashable, Sendable {
    public let editable: Bool
    public let reason: String
    public let address: String
    public let family: String
    public let scope: String
    public let managed: Bool
    public let applied: Bool

    public var id: String { "\(family)|\(address)|\(scope)" }

    public init(
        editable: Bool = true,
        reason: String = "",
        address: String,
        family: String = "inet",
        scope: String = "global",
        managed: Bool = false,
        applied: Bool = true
    ) {
        self.editable = editable
        self.reason = reason
        self.address = address
        self.family = family
        self.scope = scope
        self.managed = managed
        self.applied = applied
    }

    public init?(payload: [String: Any]) {
        let addr = v261String(payload["address"])
        guard !addr.isEmpty else { return nil }
        editable = v261Bool(payload["editable"])
        reason = v261String(payload["reason"])
        address = addr
        family = v261String(payload["family"])
        scope = v261String(payload["scope"])
        managed = v261Bool(payload["managed"])
        applied = v261Bool(payload["applied"])
    }
}

public struct HostNetworkInterface: Identifiable, Hashable, Sendable {
    public let backend: String
    public let reason: String
    public let index: Int
    public let name: String
    public let state: String
    public let linkState: String
    public let mac: String
    public let mtu: Int
    public let flags: [String]
    public let addresses: [HostNetworkAddress]

    public var id: String { "\(index):\(name)" }

    public var isUp: Bool {
        let normalized = state.lowercased()
        let linkNormalized = linkState.lowercased()
        return normalized == "up" || linkNormalized == "up" || flags.contains { $0.uppercased() == "UP" }
    }

    public init?(payload: [String: Any]) {
        let name = v261String(payload["name"])
        guard !name.isEmpty else { return nil }
        backend = v261String(payload["backend"])
        reason = v261String(payload["reason"])
        index = v261Int(payload["index"])
        self.name = name
        state = v261String(payload["state"])
        linkState = v261String(payload["linkState"])
        mac = v261String(payload["mac"])
        mtu = v261Int(payload["mtu"])
        flags = (payload["flags"] as? [Any])?.map(v261String).filter { !$0.isEmpty } ?? []
        addresses = (payload["addresses"] as? [[String: Any]] ?? [])
            .compactMap(HostNetworkAddress.init(payload:))
    }
}

public struct HostNetworkNextHop: Hashable, Sendable {
    public let gateway: String
    public let interface: String
    public let weight: Int

    public init(gateway: String = "", interface: String = "", weight: Int = 1) {
        self.gateway = gateway
        self.interface = interface
        self.weight = weight
    }

    public init(payload: [String: Any]) {
        gateway = v261String(payload["gateway"])
        interface = v261String(payload["interface"])
        weight = v261Int(payload["weight"], default: 1)
    }

    public func toPayload() -> [String: Any] {
        var map: [String: Any] = ["weight": weight]
        if !gateway.isEmpty { map["gateway"] = gateway }
        if !interface.isEmpty { map["interface"] = interface }
        return map
    }
}

public struct HostNetworkRoute: Identifiable, Hashable, Sendable {
    public let editable: Bool
    public let reason: String
    public let source: String
    public let destination: String
    public let gateway: String?
    public let interface: String?
    public let metric: Int
    public let table: String
    public let protocolName: String
    public let scope: String
    public let family: String
    public let readOnly: Bool
    public let nextHops: [HostNetworkNextHop]
    public let managed: Bool
    public let applied: Bool

    public var id: String {
        "\(family)|\(table)|\(destination)|\(gateway ?? "")|\(interface ?? "")|\(metric)"
    }

    public init(
        editable: Bool = true,
        reason: String = "",
        source: String = "",
        destination: String,
        gateway: String? = nil,
        interface: String? = nil,
        metric: Int = 0,
        table: String = "main",
        protocolName: String = "",
        scope: String = "",
        family: String = "inet",
        readOnly: Bool = false,
        nextHops: [HostNetworkNextHop] = [],
        managed: Bool = false,
        applied: Bool = true
    ) {
        self.editable = editable
        self.reason = reason
        self.source = source
        self.destination = destination
        self.gateway = gateway
        self.interface = interface
        self.metric = metric
        self.table = table
        self.protocolName = protocolName
        self.scope = scope
        self.family = family
        self.readOnly = readOnly
        self.nextHops = nextHops
        self.managed = managed
        self.applied = applied
    }

    public init?(payload: [String: Any]) {
        let dest = v261String(payload["destination"])
        guard !dest.isEmpty else { return nil }
        editable = v261Bool(payload["editable"])
        reason = v261String(payload["reason"])
        source = v261String(payload["source"])
        destination = dest
        let gw = v261String(payload["gateway"])
        gateway = gw.isEmpty ? nil : gw
        let iface = v261String(payload["interface"])
        interface = iface.isEmpty ? nil : iface
        metric = v261Int(payload["metric"])
        table = v261String(payload["table"])
        protocolName = v261String(payload["protocol"])
        scope = v261String(payload["scope"])
        family = v261String(payload["family"])
        readOnly = v261Bool(payload["readOnly"])
        nextHops = (payload["nextHops"] as? [[String: Any]] ?? [])
            .map(HostNetworkNextHop.init(payload:))
        managed = v261Bool(payload["managed"])
        applied = v261Bool(payload["applied"])
    }

    public func toPayload() -> [String: Any] {
        var map: [String: Any] = [
            "destination": destination,
            "family": family.isEmpty ? "inet" : family,
            "metric": metric,
        ]
        if let gateway, !gateway.isEmpty { map["gateway"] = gateway }
        if let interface, !interface.isEmpty { map["interface"] = interface }
        if !table.isEmpty { map["table"] = table }
        if !protocolName.isEmpty { map["protocol"] = protocolName }
        if !scope.isEmpty { map["scope"] = scope }
        if !source.isEmpty { map["source"] = source }
        if !nextHops.isEmpty { map["nextHops"] = nextHops.map { $0.toPayload() } }
        return map
    }
}

public struct HostNetworkOverview: Hashable, Sendable {
    public let persistence: HostNetworkPersistence
    public let interfaces: [HostNetworkInterface]
    public let routes: [HostNetworkRoute]

    public init(
        persistence: HostNetworkPersistence = HostNetworkPersistence(),
        interfaces: [HostNetworkInterface] = [],
        routes: [HostNetworkRoute] = []
    ) {
        self.persistence = persistence
        self.interfaces = interfaces
        self.routes = routes
    }

    public init(payload: [String: Any]) {
        if let persistencePayload = payload["persistence"] as? [String: Any] {
            persistence = HostNetworkPersistence(payload: persistencePayload)
        } else {
            persistence = HostNetworkPersistence()
        }
        interfaces = (payload["interfaces"] as? [[String: Any]] ?? [])
            .compactMap(HostNetworkInterface.init(payload:))
        routes = (payload["routes"] as? [[String: Any]] ?? [])
            .compactMap(HostNetworkRoute.init(payload:))
    }
}

public struct HostNetworkRouteCheckResult: Hashable, Sendable {
    public let reachable: Bool
    public let message: String
    public let skipped: Bool
    public let failed: Bool

    public init(reachable: Bool, message: String, skipped: Bool = false, failed: Bool = false) {
        self.reachable = reachable
        self.message = message
        self.skipped = skipped
        self.failed = failed
    }

    public init(payload: [String: Any]) {
        reachable = v261Bool(payload["reachable"])
        message = v261String(payload["message"])
        skipped = v261Bool(payload["skipped"])
        failed = v261Bool(payload["failed"])
    }
}

// MARK: - PostgreSQL 与 MySQL 密码检测

public struct PostgresqlUserRow: Identifiable, Hashable, Sendable {
    public let username: String
    public let password: String
    public let description: String
    public let superUser: Bool
    public let isProtected: Bool
    public let databases: [String]

    public var id: String { username }

    public init?(payload: [String: Any]) {
        let username = v261String(payload["username"])
        guard !username.isEmpty else { return nil }
        self.username = username
        password = v261String(payload["password"])
        description = v261String(payload["description"])
        superUser = v261Bool(payload["superUser"])
        isProtected = v261Bool(payload["protected"])
        databases = (payload["databases"] as? [Any])?.map(v261String).filter { !$0.isEmpty } ?? []
    }
}

public struct PasswordCheckResult: Hashable, Sendable {
    public let users: [String]

    public var hasConflicts: Bool { !users.isEmpty }

    public init(users: [String]) {
        self.users = users
    }
}

// MARK: - 网站 DNS 记录与批量切换 PHP

public struct WebsiteDnsAccountOption: Identifiable, Hashable, Sendable {
    public let id: Int
    public let name: String
    public let type: String

    public init?(payload: [String: Any]) {
        let id = v261Int(payload["id"])
        guard id > 0 else { return nil }
        self.id = id
        let rawName = v261String(payload["name"])
        name = rawName.isEmpty ? "#\(id)" : rawName
        type = v261String(payload["type"])
    }
}

public struct WebsiteDnsZone: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let commentLimit: Int?

    public init?(payload: [String: Any]) {
        let id = v261String(payload["id"])
        let name = v261String(payload["name"])
        guard !id.isEmpty, !name.isEmpty else { return nil }
        self.id = id
        self.name = name
        if payload["commentLimit"] != nil {
            commentLimit = v261Int(payload["commentLimit"])
        } else {
            commentLimit = nil
        }
    }
}

public enum WebsiteDnsRecordType: String, CaseIterable, Identifiable, Sendable {
    case A
    case AAAA
    case CNAME
    case MX
    case TXT
    case SRV
    case NS
    case CAA

    public var id: String { rawValue }
}

public struct WebsiteDnsRecord: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let type: String
    public let value: String
    public let ttl: Int
    public let priority: Int
    public let proxied: Bool
    public let remark: String
    public let line: String
    public let status: String
    public let alias: String
    public let setIdentifier: String
    public let readOnly: Bool
    public let deleteProtected: Bool

    public init?(payload: [String: Any]) {
        let id = v261String(payload["id"])
        guard !id.isEmpty else { return nil }
        self.id = id
        name = v261String(payload["name"])
        type = v261String(payload["type"])
        value = v261String(payload["value"])
        ttl = v261Int(payload["ttl"], default: 600)
        priority = v261Int(payload["priority"])
        proxied = v261Bool(payload["proxied"])
        remark = v261String(payload["remark"])
        line = v261String(payload["line"])
        status = v261String(payload["status"])
        alias = v261String(payload["alias"])
        setIdentifier = v261String(payload["setIdentifier"])
        readOnly = v261Bool(payload["readOnly"])
        deleteProtected = v261Bool(payload["deleteProtected"])
    }
}

public struct WebsitePhpBatchItemResult: Identifiable, Hashable, Sendable {
    public let id: Int
    public let domain: String
    public let status: String
    public let message: String

    public var isSuccess: Bool {
        let normalized = status.lowercased()
        return normalized == "success" || normalized == "ok" || normalized == "succeeded"
    }

    public init(payload: [String: Any]) {
        id = v261Int(payload["id"])
        domain = v261String(payload["domain"])
        status = v261String(payload["status"])
        message = v261String(payload["message"])
    }
}

// MARK: - 2.6.1 增量能力

public struct AiAccountModelEntry: Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var contextWindow: String
    public var maxTokens: String
    public var reasoning: Bool

    public init(
        id: String = "",
        name: String = "",
        contextWindow: String = "",
        maxTokens: String = "",
        reasoning: Bool = false
    ) {
        self.id = id
        self.name = name
        self.contextWindow = contextWindow
        self.maxTokens = maxTokens
        self.reasoning = reasoning
    }

    public func toPayload() -> [String: Any] {
        var map: [String: Any] = [
            "id": id.trimmingCharacters(in: .whitespaces),
            "name": name.trimmingCharacters(in: .whitespaces).isEmpty
                ? id.trimmingCharacters(in: .whitespaces)
                : name.trimmingCharacters(in: .whitespaces),
        ]
        if let ctx = Int(contextWindow.trimmingCharacters(in: .whitespaces)), ctx > 0 {
            map["contextWindow"] = ctx
        }
        if let max = Int(maxTokens.trimmingCharacters(in: .whitespaces)), max > 0 {
            map["maxTokens"] = max
        }
        if reasoning {
            map["reasoning"] = true
        }
        return map
    }
}

public struct DiskPartitionDependencies: Hashable, Sendable {
    public let installed: Bool

    public init(installed: Bool = true) {
        self.installed = installed
    }

    public init(payload: [String: Any]) {
        installed = v261Bool(payload["installed"])
    }
}

public struct CronjobCapabilities: Hashable, Sendable {
    public let websiteSelectionVersion: Int

    public init(websiteSelectionVersion: Int = 0) {
        self.websiteSelectionVersion = websiteSelectionVersion
    }

    public init(payload: [String: Any]) {
        websiteSelectionVersion = v261Int(payload["websiteSelectionVersion"])
    }
}
