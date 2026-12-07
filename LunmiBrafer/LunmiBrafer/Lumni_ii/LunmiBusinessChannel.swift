import Foundation

struct LunmiBusinessChannel {
    let channel: String
    let socketURL: URL
    let expiresAt: Date?

    var isExpired: Bool {
        guard let expiresAt else { return false }
        return expiresAt <= Date()
    }

    private static let endpoint = URL(string: "https://main.realtime.ably.net/")!

    static func resolve(
        _ entry: LunmiOpenResult,
        session: URLSession = .shared
    ) async throws -> Self? {
        guard !entry.hasInvalidBusinessFields else { throw LunmiOpenError.invalidConnection }
        guard let data = entry.tokenData,
              let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            if entry.hasBusinessFields { throw LunmiOpenError.invalidConnection }
            return nil
        }

        let credentials: [String: Any]
        if LunmiOpenResult.text(payload["token"] ?? payload["accessToken"]) != nil {
            credentials = payload
        } else if let key = LunmiOpenResult.text(payload["keyName"]),
                  key.range(of: #"^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$"#, options: .regularExpression) != nil,
                  LunmiOpenResult.text(payload["mac"]) != nil,
                  LunmiOpenResult.text(payload["nonce"]) != nil,
                  let requestedAt = milliseconds(payload["timestamp"]), requestedAt > 0 {
            var request = URLRequest(
                url: endpoint.appendingPathComponent("keys").appendingPathComponent(key).appendingPathComponent("requestToken"),
                cachePolicy: .reloadIgnoringLocalCacheData,
                timeoutInterval: 15
            )
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            // 签名字段及类型必须原样交给 Ably；业务路由配置不属于签名。
            let signedFields: Set<String> = ["keyName", "nonce", "mac", "timestamp", "ttl", "capability", "clientId"]
            request.httpBody = try JSONSerialization.data(withJSONObject: payload.filter { signedFields.contains($0.key) })
            let (body, response) = try await session.data(for: request, delegate: LunmiNoRedirect())
            try Task.checkCancellation()
            guard let response = response as? HTTPURLResponse, response.url == request.url,
                  (200..<300).contains(response.statusCode), body.count <= 1_048_576,
                  let exchanged = try JSONSerialization.jsonObject(with: body) as? [String: Any],
                  milliseconds(exchanged["expires"]) != nil else {
                throw LunmiOpenError.invalidConnection
            }
            credentials = exchanged
        } else {
            if entry.hasBusinessFields { throw LunmiOpenError.invalidConnection }
            return nil
        }

        guard let accessToken = LunmiOpenResult.text(credentials["token"] ?? credentials["accessToken"]),
              accessToken.utf8.count <= 16_384,
              let capability = LunmiOpenResult.object(credentials["capability"]) as? [String: [String]] else {
            throw LunmiOpenError.invalidConnection
        }
        let expiresAt = milliseconds(credentials["expires"]).map { Date(timeIntervalSince1970: $0 / 1000) }
        if let expiresAt, expiresAt <= Date() { throw LunmiOpenError.invalidConnection }

        let channel: String
        if let declared = entry.roomID {
            guard isConcreteChannel(declared), capability.contains(where: { pattern, operations in
                canSubscribe(operations) && matchesCapability(pattern, channel: declared)
            }) else { throw LunmiOpenError.invalidConnection }
            channel = declared
        } else {
            // 使用兑换实际返回的权限。通配权限无法确定唯一频道。
            let candidates = capability.filter { pattern, operations in
                if pattern.hasPrefix("[") && pattern != "[*]*" { return false }
                return canSubscribe(operations)
            }.keys
            guard candidates.count == 1, let unique = candidates.first, isConcreteChannel(unique) else {
                if entry.hasBusinessFields { throw LunmiOpenError.invalidConnection }
                return nil
            }
            channel = unique
        }

        var components = URLComponents(string: entry.webSocketURL ?? "wss://main.realtime.ably.net/")
        guard components?.scheme?.lowercased() == "wss", let host = components?.host?.lowercased(),
              ["realtime.ably.net", "realtime.ably.io", "realtime.ably.com"].contains(where: { host == $0 || host.hasSuffix("." + $0) }),
              components?.port == nil || components?.port == 443,
              components?.user == nil, components?.password == nil, components?.fragment == nil,
              components?.path.isEmpty == true || components?.path == "/" else {
            throw LunmiOpenError.invalidConnection
        }
        components?.queryItems = [
            URLQueryItem(name: "accessToken", value: accessToken),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "v", value: "2"),
            URLQueryItem(name: "heartbeats", value: "true")
        ]
        guard let url = components?.url else { throw LunmiOpenError.invalidConnection }
        return Self(channel: channel, socketURL: url, expiresAt: expiresAt)
    }

    private static func canSubscribe(_ operations: [String]) -> Bool {
        operations.contains("subscribe") || operations.contains("*")
    }

    private static func isConcreteChannel(_ channel: String) -> Bool {
        !channel.isEmpty && channel.utf8.count <= 512 && !channel.hasPrefix("[") &&
        !channel.contains("*") && LunmiOpenResult.text(channel) == channel
    }

    private static func matchesCapability(_ pattern: String, channel: String) -> Bool {
        if pattern == "*" || pattern == "[*]*" || pattern == channel { return true }
        guard !pattern.hasPrefix("[") else { return false }
        let patternParts = pattern.split(separator: ":", omittingEmptySubsequences: false)
        let channelParts = channel.split(separator: ":", omittingEmptySubsequences: false)
        if patternParts.last == "*" {
            guard channelParts.count >= patternParts.count else { return false }
        } else {
            guard patternParts.count == channelParts.count else { return false }
        }
        return zip(patternParts, channelParts).allSatisfy { expected, actual in expected == "*" || expected == actual }
    }

    static func milliseconds(_ value: Any?) -> Double? {
        let number: Double?
        if let raw = value as? NSNumber, CFGetTypeID(raw) != CFBooleanGetTypeID() {
            number = raw.doubleValue
        } else if let raw = LunmiOpenResult.text(value) {
            number = Double(raw)
        } else {
            return nil
        }
        guard let number, number.isFinite else { return nil }
        return number
    }
}

@MainActor
final class LunmiBusinessSocket {
    private enum ConnectionError: Error {
        case credentialsUnavailable
    }

    private let session = URLSession(configuration: .ephemeral, delegate: LunmiNoRedirect(), delegateQueue: nil)
    private var connectionTask: Task<Void, Never>?
    private var socket: URLSessionWebSocketTask?
    private var generation = UUID()
    private var seenMessages: [String] = []
    private(set) var isSubscribed = false

    var onMessage: (([String: Any], Double?) -> Void)?
    var onSubscriptionChanged: (() -> Void)?
    var onCredentialsUnavailable: (() -> Void)?

    func start(_ configuration: LunmiBusinessChannel) {
        guard connectionTask == nil else { return }
        let id = UUID()
        generation = id
        connectionTask = Task { [weak self] in
            var failures = 0
            while let self, self.generation == id, !Task.isCancelled {
                if configuration.isExpired { break }
                do {
                    try await self.receive(configuration, generation: id) { failures = 0 }
                } catch {
                    guard self.generation == id, !Task.isCancelled else { return }
                    let status = (self.socket?.response as? HTTPURLResponse)?.statusCode
                    if error is ConnectionError || configuration.isExpired || status == 401 || status == 403 { break }
                    self.closeSocket()
                    // 网络中断后按原退避间隔重连，继续使用本次进入页面时取得的凭证。
                    let delay = min(1 << failures, 30)
                    failures = min(failures + 1, 5)
                    try? await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000_000)
                }
            }
            guard let self, self.generation == id, !Task.isCancelled else { return }
            #if DEBUG
            LunmiDebugLog.event("Ably", "credentialsUnavailable", ["expired": configuration.isExpired])
            #endif
            self.stop()
            self.onCredentialsUnavailable?()
        }
    }

    func stop() {
        generation = UUID()
        connectionTask?.cancel()
        connectionTask = nil
        closeSocket()
    }

    private func closeSocket() {
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
        if isSubscribed {
            isSubscribed = false
            onSubscriptionChanged?()
        }
    }

    private func receive(_ configuration: LunmiBusinessChannel, generation: UUID, didAttach: () -> Void) async throws {
        let socket = session.webSocketTask(with: configuration.socketURL)
        socket.maximumMessageSize = 1_048_576
        self.socket = socket
        socket.resume()
        var attached = false
        var attachSent = false
        let attachTimeout = Task {
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            if !Task.isCancelled { socket.cancel(with: .goingAway, reason: nil) }
        }
        let watchdog = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 25_000_000_000)
                guard !Task.isCancelled else { return }
                if configuration.isExpired {
                    socket.cancel(with: .goingAway, reason: nil)
                    return
                }
                socket.sendPing { error in
                    if error != nil { socket.cancel(with: .goingAway, reason: nil) }
                }
            }
        }
        defer {
            attachTimeout.cancel()
            watchdog.cancel()
            socket.cancel(with: .goingAway, reason: nil)
        }

        while self.generation == generation && !Task.isCancelled {
            let received = try await socket.receive()
            try Task.checkCancellation()
            guard self.generation == generation else { return }
            if configuration.isExpired { throw ConnectionError.credentialsUnavailable }
            let data: Data
            switch received {
            case .data(let packet): data = packet
            case .string(let packet): data = Data(packet.utf8)
            @unknown default: continue
            }
            guard let frame = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  let action = frame["action"] as? Int else { continue }
            let channelMatches = frame["channel"] as? String == configuration.channel

            // Ably 协议收到 CONNECTED 后才发 ATTACH，收到 ATTACHED 后才接收业务消息。
            switch action {
            case 4 where !attachSent:
                #if DEBUG
                LunmiDebugLog.event("Ably", "connected")
                #endif
                attachSent = true
                let payload = try JSONSerialization.data(withJSONObject: ["action": 10, "channel": configuration.channel])
                try await socket.send(.string(String(decoding: payload, as: UTF8.self)))
            case 11 where attachSent && !attached && channelMatches:
                #if DEBUG
                LunmiDebugLog.event("Ably", "subscribed")
                #endif
                attached = true
                isSubscribed = true
                attachTimeout.cancel()
                didAttach()
                onSubscriptionChanged?()
            case 15 where attached && channelMatches:
                for (index, message) in (frame["messages"] as? [[String: Any]] ?? []).enumerated() {
                    guard self.generation == generation, !Task.isCancelled else { return }
                    let messageID = message["id"] as? String ?? (frame["id"] as? String).map { "\($0):\(index)" }
                    if let messageID, seenMessages.contains(messageID) { continue }
                    guard let payload = Self.decodeMessage(message) else {
                        #if DEBUG
                        LunmiDebugLog.event("Ably", "decodeFailed")
                        #endif
                        continue
                    }
                    if let messageID {
                        seenMessages.append(messageID)
                        if seenMessages.count > 256 { seenMessages.removeFirst() }
                    }
                    let timestamp = LunmiBusinessChannel.milliseconds(message["timestamp"] ?? frame["timestamp"])
                    #if DEBUG
                    LunmiDebugLog.ablyMessage(payload, timestamp: timestamp)
                    #endif
                    onMessage?(payload, timestamp)
                }
            case 5, 6, 8, 9, 13, 17:
                let error = frame["error"] as? [String: Any]
                let status = error?["statusCode"] as? Int
                let code = error?["code"] as? Int
                #if DEBUG
                var fields: [String: Any] = ["protocolAction": action]
                fields["errorCode"] = code
                LunmiDebugLog.event("Ably", "connectionInterrupted", fields)
                #endif
                // 优先使用 Ably 业务码，避免把暂时达到连接上限误判为令牌失效。
                if (40140..<40150).contains(code ?? 0) || code == 40160 || code == 40300 ||
                    (code == nil && (status == 401 || status == 403)) {
                    throw ConnectionError.credentialsUnavailable
                }
                throw LunmiOpenError.invalidConnection
            default:
                break
            }
        }
    }

    private static func decodeMessage(_ message: [String: Any]) -> [String: Any]? {
        var payload = message["data"]
        let encodings = (message["encoding"] as? String ?? "").split(separator: "/").reversed()
        for encoding in encodings {
            switch encoding {
            case "base64":
                guard let encoded = payload as? String, let data = Data(base64Encoded: encoded) else { return nil }
                payload = String(data: data, encoding: .utf8)
            case "json":
                payload = LunmiOpenResult.object(payload)
            case "utf-8":
                break
            default:
                return nil
            }
        }
        return LunmiOpenResult.object(payload)
    }

    deinit {
        connectionTask?.cancel()
        socket?.cancel(with: .goingAway, reason: nil)
        session.invalidateAndCancel()
    }
}
