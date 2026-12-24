import Combine
import Foundation

// MARK: - Passkey 模型

public struct NativePasskeyItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let createdAt: String
    public let lastUsedAt: String

    public init(
        id: String,
        name: String = "",
        createdAt: String = "",
        lastUsedAt: String = ""
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
    }

    public init?(payload: [String: Any]) {
        let parsedId = dpString(payload["id"])
        guard !parsedId.isEmpty else { return nil }
        self.id = parsedId
        self.name = dpString(payload["name"])
        self.createdAt = dpString(payload["createdAt"])
        self.lastUsedAt = dpString(payload["lastUsedAt"])
    }
}

public struct NativePasskeyState: Equatable, Sendable {
    public let serverId: String
    public let serverName: String
    public let serverUrl: String
    public let securityEntrance: String
    public let isOnePanel: Bool
    public let isHttps: Bool
    public let isTrustedHttps: Bool
    public let sessionSupported: Bool
    public let passkeySetting: Bool
    public let passkeySupported: Bool
    public let passkeyLoginAvailable: Bool
    public let canRegisterPasskey: Bool
    public let availabilityReason: String
    public let issueCode: String
    public let needsCaptcha: Bool
    public let captchaId: String
    public let captchaImage: String
    public let sessionActive: Bool
    public let mfaRequired: Bool
    public let mfaPendingSessionId: String
    public let userName: String
    public let mfaEnabled: Bool
    public let mfaInterval: Int
    public let passkeysSupported: Bool
    public let passkeyLoadError: String
    public let passkeys: [NativePasskeyItem]

    public init(
        serverId: String = "",
        serverName: String = "",
        serverUrl: String = "",
        securityEntrance: String = "",
        isOnePanel: Bool = false,
        isHttps: Bool = false,
        isTrustedHttps: Bool = false,
        sessionSupported: Bool = false,
        passkeySetting: Bool = false,
        passkeySupported: Bool = false,
        passkeyLoginAvailable: Bool = false,
        canRegisterPasskey: Bool = false,
        availabilityReason: String = "",
        issueCode: String = "",
        needsCaptcha: Bool = false,
        captchaId: String = "",
        captchaImage: String = "",
        sessionActive: Bool = false,
        mfaRequired: Bool = false,
        mfaPendingSessionId: String = "",
        userName: String = "",
        mfaEnabled: Bool = false,
        mfaInterval: Int = 0,
        passkeysSupported: Bool = true,
        passkeyLoadError: String = "",
        passkeys: [NativePasskeyItem] = []
    ) {
        self.serverId = serverId
        self.serverName = serverName
        self.serverUrl = serverUrl
        self.securityEntrance = securityEntrance
        self.isOnePanel = isOnePanel
        self.isHttps = isHttps
        self.isTrustedHttps = isTrustedHttps
        self.sessionSupported = sessionSupported
        self.passkeySetting = passkeySetting
        self.passkeySupported = passkeySupported
        self.passkeyLoginAvailable = passkeyLoginAvailable
        self.canRegisterPasskey = canRegisterPasskey
        self.availabilityReason = availabilityReason
        self.issueCode = issueCode
        self.needsCaptcha = needsCaptcha
        self.captchaId = captchaId
        self.captchaImage = captchaImage
        self.sessionActive = sessionActive
        self.mfaRequired = mfaRequired
        self.mfaPendingSessionId = mfaPendingSessionId
        self.userName = userName
        self.mfaEnabled = mfaEnabled
        self.mfaInterval = mfaInterval
        self.passkeysSupported = passkeysSupported
        self.passkeyLoadError = passkeyLoadError
        self.passkeys = passkeys
    }

    public init(payload: [String: Any]) {
        self.serverId = dpString(payload["serverId"])
        self.serverName = dpString(payload["serverName"])
        self.serverUrl = dpString(payload["serverUrl"])
        self.securityEntrance = dpString(payload["securityEntrance"])
        self.isOnePanel = dpBool(payload["isOnePanel"])
        self.isHttps = dpBool(payload["isHttps"])
        self.isTrustedHttps = dpBool(payload["isTrustedHttps"])
        self.sessionSupported = dpBool(payload["sessionSupported"])
        self.passkeySetting = dpBool(payload["passkeySetting"])
        self.passkeySupported = dpBool(payload["passkeySupported"])
        self.passkeyLoginAvailable = dpBool(payload["passkeyLoginAvailable"])
        self.canRegisterPasskey = dpBool(payload["canRegisterPasskey"])
        self.availabilityReason = dpString(payload["availabilityReason"])
        self.issueCode = dpString(payload["issueCode"])
        self.needsCaptcha = dpBool(payload["needsCaptcha"])
        self.captchaId = dpString(payload["captchaId"])
        self.captchaImage = dpString(payload["captchaImage"])
        self.sessionActive = dpBool(payload["sessionActive"])
        self.mfaRequired = dpBool(payload["mfaRequired"])
        self.mfaPendingSessionId = dpString(payload["mfaPendingSessionId"])
        self.userName = dpString(payload["userName"])
        self.mfaEnabled = dpBool(payload["mfaEnabled"])
        self.mfaInterval = dpInt(payload["mfaInterval"])
        self.passkeysSupported = payload["passkeysSupported"] == nil
            ? true
            : dpBool(payload["passkeysSupported"])
        self.passkeyLoadError = dpString(payload["passkeyLoadError"])
        let rawPasskeys = payload["passkeys"] as? [Any] ?? []
        self.passkeys = rawPasskeys.compactMap { item in
            guard let dict = item as? [String: Any] else { return nil }
            return NativePasskeyItem(payload: dict)
        }
    }

    fileprivate func updating(
        needsCaptcha: Bool? = nil,
        captchaId: String? = nil,
        captchaImage: String? = nil,
        mfaRequired: Bool? = nil,
        mfaPendingSessionId: String? = nil
    ) -> NativePasskeyState {
        NativePasskeyState(
            serverId: serverId,
            serverName: serverName,
            serverUrl: serverUrl,
            securityEntrance: securityEntrance,
            isOnePanel: isOnePanel,
            isHttps: isHttps,
            isTrustedHttps: isTrustedHttps,
            sessionSupported: sessionSupported,
            passkeySetting: passkeySetting,
            passkeySupported: passkeySupported,
            passkeyLoginAvailable: passkeyLoginAvailable,
            canRegisterPasskey: canRegisterPasskey,
            availabilityReason: availabilityReason,
            issueCode: issueCode,
            needsCaptcha: needsCaptcha ?? self.needsCaptcha,
            captchaId: captchaId ?? self.captchaId,
            captchaImage: captchaImage ?? self.captchaImage,
            sessionActive: sessionActive,
            mfaRequired: mfaRequired ?? self.mfaRequired,
            mfaPendingSessionId: mfaPendingSessionId ?? self.mfaPendingSessionId,
            userName: userName,
            mfaEnabled: mfaEnabled,
            mfaInterval: mfaInterval,
            passkeysSupported: passkeysSupported,
            passkeyLoadError: passkeyLoadError,
            passkeys: passkeys
        )
    }
}

// MARK: - Passkey 安全会话 Store

@MainActor
public final class PasskeySecurityStore: ObservableObject {
    private let channel: any DataChannel
    @Published public private(set) var state: NativePasskeyState?
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var isWorking: Bool = false
    @Published public var errorMessage: String?

    public init(channel: any DataChannel) {
        self.channel = channel
    }

    public func load(refreshCaptcha: Bool = false) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let raw = try await channel.invoke(
                "getNativePasskeyState",
                arguments: ["refreshCaptcha": refreshCaptcha]
            )
            let payload = raw as? [String: Any] ?? [:]
            if let nested = payload["state"] as? [String: Any] {
                state = NativePasskeyState(payload: nested)
            } else if !payload.isEmpty {
                state = NativePasskeyState(payload: payload)
            }
            let err = extractError(from: payload)
            errorMessage = err.isEmpty ? nil : err
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func refreshCaptcha() async {
        isWorking = true
        defer { isWorking = false }
        do {
            let raw = try await channel.invoke("refreshNativePanelCaptcha", arguments: nil)
            let payload = raw as? [String: Any] ?? [:]
            if payload["success"] != nil && !dpBool(payload["success"]) {
                _ = applyStateIfPresent(from: payload)
                let err = extractError(from: payload)
                errorMessage = err.isEmpty ? nil : err
                return
            }
            if !applyStateIfPresent(from: payload) {
                if let current = state,
                   payload["captchaId"] != nil || payload["captchaImage"] != nil {
                    state = current.updating(
                        needsCaptcha: true,
                        captchaId: dpString(payload["captchaId"]),
                        captchaImage: dpString(payload["captchaImage"])
                    )
                } else {
                    await reloadStateSilently(refreshCaptcha: false)
                }
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func signInWithPasskey(
        confirmUntrusted: Bool,
        entranceCode: String = ""
    ) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        let args: [String: Any] = [
            "confirmUntrusted": confirmUntrusted,
            "entranceCode": entranceCode.trimmingCharacters(in: .whitespacesAndNewlines),
        ]
        return await performMutation("signInNativeWithPasskey", arguments: args)
    }

    public func signInWithPassword(
        username: String,
        password: String,
        captcha: String,
        entranceCode: String,
        confirmUntrusted: Bool
    ) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        let args: [String: Any] = [
            "username": username.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password,
            "captcha": captcha.trimmingCharacters(in: .whitespacesAndNewlines),
            "captchaId": state?.captchaId ?? "",
            "entranceCode": entranceCode.trimmingCharacters(in: .whitespacesAndNewlines),
            "confirmUntrusted": confirmUntrusted,
        ]
        do {
            let raw = try await channel.invoke("signInNativePanelPassword", arguments: args)
            let payload = raw as? [String: Any] ?? [:]
            let appliedState = applyStateIfPresent(from: payload)
            let mfaRequired = dpBool(payload["mfaRequired"]) || (state?.mfaRequired == true)
            let mfaSessionId = nonEmptyString(
                dpString(payload["mfaPendingSessionId"]),
                dpString(payload["sessionId"])
            )
            if !appliedState, let current = state, mfaRequired || !mfaSessionId.isEmpty {
                state = current.updating(
                    mfaRequired: true,
                    mfaPendingSessionId: mfaSessionId
                )
            }

            let explicitSuccess = payload["success"] != nil ? dpBool(payload["success"]) : nil
            if explicitSuccess == true || (explicitSuccess == nil && appliedState && state?.sessionActive == true) {
                if !appliedState {
                    await reloadStateSilently(refreshCaptcha: false)
                }
                errorMessage = nil
                return true
            }

            let err = extractError(from: payload)
            if mfaRequired || !mfaSessionId.isEmpty {
                if !appliedState {
                    await reloadStateSilently(refreshCaptcha: false)
                }
                errorMessage = err.isEmpty ? nil : err
                return false
            }

            if !appliedState {
                await reloadStateSilently(refreshCaptcha: false)
            }
            errorMessage = err.isEmpty ? nil : err
            return false
        } catch {
            errorMessage = error.localizedDescription
            await reloadStateSilently(refreshCaptcha: false)
            return false
        }
    }

    public func verifyMfa(code: String, entranceCode: String = "") async -> Bool {
        isWorking = true
        defer { isWorking = false }
        let args: [String: Any] = [
            "code": code.trimmingCharacters(in: .whitespacesAndNewlines),
            "sessionId": state?.mfaPendingSessionId ?? "",
            "entranceCode": entranceCode.trimmingCharacters(in: .whitespacesAndNewlines),
        ]
        return await performMutation("verifyNativePanelMfa", arguments: args)
    }

    public func registerPasskey(name: String) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        let args: [String: Any] = [
            "name": name.trimmingCharacters(in: .whitespacesAndNewlines),
        ]
        return await performMutation("registerNativePasskey", arguments: args)
    }

    public func deletePasskey(id: String) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        let args: [String: Any] = ["id": id]
        return await performMutation("deleteNativePasskey", arguments: args)
    }

    public func signOut() async -> Bool {
        isWorking = true
        defer { isWorking = false }
        do {
            let raw = try await channel.invoke("signOutNativePanelSession", arguments: nil)
            if raw == nil {
                await reloadStateSilently(refreshCaptcha: false)
                errorMessage = nil
                return true
            }
            if let flag = raw as? Bool {
                if flag {
                    await reloadStateSilently(refreshCaptcha: false)
                    errorMessage = nil
                }
                return flag
            }
            let payload = raw as? [String: Any] ?? [:]
            let appliedState = applyStateIfPresent(from: payload)
            let succeeded = payload["success"] != nil ? dpBool(payload["success"]) : true
            if !appliedState {
                await reloadStateSilently(refreshCaptcha: false)
            }
            if succeeded {
                errorMessage = nil
                return true
            }
            let err = extractError(from: payload)
            errorMessage = err.isEmpty ? nil : err
            return false
        } catch {
            // 远端吊销失败时本地会话已被清除，静默刷新状态并保留告警提示。
            let message = error.localizedDescription
            await reloadStateSilently(refreshCaptcha: false)
            errorMessage = message
            return false
        }
    }

    public func openWebEntrance() async -> Bool {
        guard let current = state, !current.serverUrl.isEmpty else { return false }
        isWorking = true
        defer { isWorking = false }
        do {
            _ = try await channel.invoke(
                "openHarmonyPanelEntrance",
                arguments: [
                    "serverUrl": current.serverUrl,
                    "securityEntrance": current.securityEntrance,
                ]
            )
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - 内部响应解析

    private func performMutation(_ method: String, arguments: [String: Any]) async -> Bool {
        do {
            let raw = try await channel.invoke(method, arguments: arguments)
            let payload = raw as? [String: Any] ?? [:]
            let appliedState = applyStateIfPresent(from: payload)
            let succeeded = payload["success"] != nil ? dpBool(payload["success"]) : appliedState
            if succeeded {
                if !appliedState {
                    await reloadStateSilently(refreshCaptcha: false)
                }
                errorMessage = nil
                return true
            }
            let err = extractError(from: payload)
            errorMessage = err.isEmpty ? nil : err
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func applyStateIfPresent(from payload: [String: Any]) -> Bool {
        if let nested = payload["state"] as? [String: Any] {
            state = NativePasskeyState(payload: nested)
            return true
        }
        if payload["serverUrl"] != nil || payload["sessionSupported"] != nil {
            state = NativePasskeyState(payload: payload)
            return true
        }
        return false
    }

    private func reloadStateSilently(refreshCaptcha: Bool) async {
        do {
            let raw = try await channel.invoke(
                "getNativePasskeyState",
                arguments: ["refreshCaptcha": refreshCaptcha]
            )
            let payload = raw as? [String: Any] ?? [:]
            if let nested = payload["state"] as? [String: Any] {
                state = NativePasskeyState(payload: nested)
            } else if !payload.isEmpty {
                state = NativePasskeyState(payload: payload)
            }
        } catch {
            if errorMessage == nil {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func extractError(from payload: [String: Any]) -> String {
        nonEmptyString(dpString(payload["error"]), dpString(payload["message"]))
    }

    private func nonEmptyString(_ first: String, _ second: String) -> String {
        let trimmedFirst = first.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedFirst.isEmpty { return trimmedFirst }
        return second.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
