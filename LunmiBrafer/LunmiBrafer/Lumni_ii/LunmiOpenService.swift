import Foundation
import Security

enum LunmiOpenError: Error {
    case deviceIdentityUnavailable
    case invalidResponse
    case invalidConnection
}

struct LunmiDeviceIdentity {
    static let appID = "46612102"

    let deviceID: String
    let appVersion: String

    static func load() throws -> Self {
        let keychainItem: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Bundle.main.bundleIdentifier ?? "com.lunmi.LunmiBrafer",
            kSecAttrAccount as String: "lunmi.startup.device"
        ]
        var query = keychainItem
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecReturnData as String] = true
        var stored: CFTypeRef?
        var status = SecItemCopyMatching(query as CFDictionary, &stored)

        if status == errSecItemNotFound {
            var entry = keychainItem
            entry[kSecValueData as String] = Data(UUID().uuidString.utf8)
            entry[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let result = SecItemAdd(entry as CFDictionary, nil)
            guard result == errSecSuccess || result == errSecDuplicateItem else {
                throw LunmiOpenError.deviceIdentityUnavailable
            }
            status = SecItemCopyMatching(query as CFDictionary, &stored)
        }

        guard status == errSecSuccess,
              let data = stored as? Data,
              let identifier = String(data: data, encoding: .utf8),
              UUID(uuidString: identifier) != nil,
              let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              !version.isEmpty else {
            throw LunmiOpenError.deviceIdentityUnavailable
        }
        return Self(deviceID: identifier + appID, appVersion: version)
    }
}

struct LunmiOpenResult {
    var url: URL
    let tokenData: Data?
    let roomID: String?
    let webSocketURL: String?
    let hasBusinessFields: Bool
    let hasInvalidBusinessFields: Bool

    init(_ response: [String: Any]) throws {
        let code = response["twilightLanternDiscover"] ?? response["code"]
        let value = response["roomBloomEcho"] ?? response["h5Url"]
        guard let code = code as? NSNumber, CFGetTypeID(code) != CFBooleanGetTypeID(),
              code.doubleValue == 0,
              let url = Self.httpsURL(value) else {
            throw LunmiOpenError.invalidResponse
        }

        self.url = url
        let token = Self.object(response["dialogueStarlightShelter"] ?? response["longtoken"])
        if let token, !token.isEmpty {
            tokenData = try JSONSerialization.data(withJSONObject: token, options: [.sortedKeys])
        } else {
            tokenData = nil
        }
        let room = response["roomId"] ?? token?["roomId"]
        let socket = response["webSocketUrl"] ?? token?["webSocketUrl"]
        roomID = Self.text(room)
        webSocketURL = Self.text(socket)
        hasBusinessFields = Self.isPresent(room) || Self.isPresent(socket)
        hasInvalidBusinessFields = (Self.isPresent(room) && roomID == nil) || (Self.isPresent(socket) && webSocketURL == nil)
    }

    static func isPresent(_ value: Any?) -> Bool {
        guard let value else { return false }
        return !(value is NSNull)
    }

    static func httpsURL(_ value: Any?) -> URL? {
        guard let string = text(value), string.utf8.count <= 8192,
              let parts = URLComponents(string: string), parts.scheme?.lowercased() == "https",
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil, parts.port == nil || parts.port == 443 else {
            return nil
        }
        return parts.url
    }

    static func sameOrigin(_ first: URL?, _ second: URL) -> Bool {
        guard let first, httpsURL(first.absoluteString) != nil, httpsURL(second.absoluteString) != nil else { return false }
        return first.host?.lowercased() == second.host?.lowercased()
    }

    static func sameDocument(_ first: URL?, _ second: URL) -> Bool {
        guard let first else { return false }
        if first.isFileURL && second.isFileURL {
            return first.standardizedFileURL.path == second.standardizedFileURL.path
        }
        guard sameOrigin(first, second),
              let left = URLComponents(url: first, resolvingAgainstBaseURL: false),
              let right = URLComponents(url: second, resolvingAgainstBaseURL: false) else { return false }
        return left.percentEncodedPath == right.percentEncodedPath && left.percentEncodedQuery == right.percentEncodedQuery
    }

    static func text(_ value: Any?) -> String? {
        guard let string = value as? String,
              string.rangeOfCharacter(from: .controlCharacters) == nil else { return nil }
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func object(_ value: Any?) -> [String: Any]? {
        if let object = value as? [String: Any] { return object }
        guard let string = value as? String, string.utf8.count <= 1_048_576 else { return nil }
        return (try? JSONSerialization.jsonObject(with: Data(string.utf8))) as? [String: Any]
    }
}

final class LunmiNoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        // 防止设备标识、令牌或支付材料被重定向至其他服务。
        completionHandler(nil)
    }
}

struct LunmiOpenService {
    static let faceOrigin = "https://lunmi.0sc8fcvanc9gf8ckb40o.shop"
    static let faceHost = "lunmi.0sc8fcvanc9gf8ckb40o.shop"
    private static let endpoint = URL(string: faceOrigin + "/gentle7/echo/petal")!

    let identity: LunmiDeviceIdentity
    var session: URLSession = .shared

    func open(pushToken: String?) async throws -> LunmiOpenResult {
        var request = URLRequest(url: Self.endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(LunmiDeviceIdentity.appID, forHTTPHeaderField: "branchSoftnessStory")
        request.setValue(identity.appVersion, forHTTPHeaderField: "softnessPaperDream")
        request.setValue(identity.deviceID, forHTTPHeaderField: "sereneMeetingGarden")

        var payload: [String: String] = [:]
        if let pushToken, !pushToken.isEmpty { payload["horizonDriftFriendship"] = pushToken }
        request.httpBody = try JSONEncoder().encode(payload)

        #if DEBUG
        LunmiDebugLog.event("Open", "request", [
            "source": "native", "method": "POST", "endpoint": Self.endpoint.absoluteString,
            "hasAccount": false, "hasPushToken": pushToken?.isEmpty == false
        ])
        #endif
        let body: Data
        let response: URLResponse
        do {
            (body, response) = try await session.data(for: request, delegate: LunmiNoRedirect())
        } catch {
            #if DEBUG
            LunmiDebugLog.transportFailure("Open", source: "native", error: error)
            #endif
            throw error
        }
        try Task.checkCancellation()
        #if DEBUG
        LunmiDebugLog.openResponse(status: (response as? HTTPURLResponse)?.statusCode, body: body)
        #endif
        guard let response = response as? HTTPURLResponse,
              (200..<300).contains(response.statusCode), response.url == request.url,
              body.count <= 1_048_576,
              let json = try JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            throw LunmiOpenError.invalidResponse
        }
        return try LunmiOpenResult(json)
    }
}
