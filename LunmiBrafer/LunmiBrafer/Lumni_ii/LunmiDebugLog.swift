import Foundation
import CoreFoundation

#if DEBUG
enum LunmiDebugLog {
    static func event(_ topic: String, _ name: String, _ fields: [String: Any] = [:]) {
        guard let bytes = try? JSONSerialization.data(withJSONObject: fields, options: [.sortedKeys, .withoutEscapingSlashes]),
              let text = String(data: bytes, encoding: .utf8) else { return }
        NSLog("[Lunmi][%@] %@ %@", topic, name, text)
    }

    static func transportFailure(_ topic: String, source: String, error: Error) {
        var fields: [String: Any] = ["source": source]
        if let urlError = error as? URLError {
            fields["urlErrorCode"] = urlError.errorCode
        } else {
            fields["cancelled"] = error is CancellationError
        }
        event(topic, "transportFailure", fields)
    }

    static func openResponse(status: Int?, body: Data) {
        let reply = jsonObject(body)
        var fields: [String: Any] = ["source": "native", "bytes": body.count, "isObject": reply != nil]
        fields["httpStatus"] = status
        if let reply {
            fields["code"] = code(reply["twilightLanternDiscover"] ?? reply["code"])
            fields["isNewUser"] = bool(reply["softnessBreezeBloom"] ?? reply["isNewUser"])
            let address = reply["roomBloomEcho"] ?? reply["h5Url"]
            fields["hasH5Url"] = hasValue(address)
            fields["isHTTPSDestination"] = LunmiOpenResult.httpsURL(address) != nil
            fields["h5Host"] = urlHost(address)
            let tokenValue = reply["dialogueStarlightShelter"] ?? reply["longtoken"]
            let token = LunmiOpenResult.object(tokenValue)
            fields["hasLongToken"] = hasValue(tokenValue)
            fields["hasRoomId"] = hasValue(reply["roomId"] ?? token?["roomId"])
            fields["hasWebSocketUrl"] = hasValue(reply["webSocketUrl"] ?? token?["webSocketUrl"])
        }
        event("Open", "response", fields)
    }

    static func registrationOpenEvent(_ message: Any) {
        guard let input = message as? [String: Any],
              let phase = input["phase"] as? String,
              ["request", "response", "transportFailure"].contains(phase) else { return }
        var fields: [String: Any] = ["source": "registration", "path": "/client/face-verification/open"]
        if let status = code(input["httpStatus"]), (100...599).contains(status) {
            fields["httpStatus"] = status
        }
        fields["code"] = code(input["code"])
        for key in ["isNewUser", "hasH5Url", "hasLongToken", "hasRoomId", "hasWebSocketUrl", "isObject"] {
            fields[key] = bool(input[key])
        }
        event("Open", phase, fields)
    }

    static func receiptResponse(path: String, status: Int?, body: Data) {
        let reply = jsonObject(body)
        var fields: [String: Any] = [
            "source": "A.coins", "path": path, "bytes": body.count,
            "isObject": reply != nil, "hasData": hasValue(reply?["data"])
        ]
        fields["httpStatus"] = status
        fields["code"] = code(reply?["code"])
        event("Receipt", "deliveryResponse", fields)
    }

    static func ablyMessage(_ payload: [String: Any], timestamp: Double?) {
        var fields: [String: Any] = ["fieldCount": payload.count]
        fields["timestampMs"] = timestamp
        if let action = payload["myceliumEmboss"] as? String {
            let known = ["linkSuccessMessage", "pay", "logout", "openBrowser"]
            fields["myceliumEmboss"] = known.contains(action) ? action : "unknown"
        }
        let pushType = code(payload["flaxTendril"])
        if pushType == 1 || pushType == 2 { fields["flaxTendril"] = pushType }
        if hasValue(payload["url"]) { fields["urlHost"] = urlHost(payload["url"]) ?? "invalid" }
        if let data = LunmiOpenResult.object(payload["data"]) {
            var details: [String: Any] = ["fieldCount": data.count]
            if hasValue(data["azimuthalAperture"]) { details["azimuthalAperture"] = "[redacted]" }
            if hasValue(data["muslinMoor"]) { details["muslinMoor"] = "[redacted]" }
            if hasValue(data["tealConcord"]) { details["tealConcordHost"] = urlHost(data["tealConcord"]) ?? "invalid" }
            fields["data"] = details
        }
        event("Ably", "message", fields)
    }

    // 仅复制明确允许的字段，原始回包、令牌、收据和未知内容不进入日志。
    private static func jsonObject(_ body: Data) -> [String: Any]? {
        guard body.count <= 1_048_576 else { return nil }
        return (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
    }

    private static func bool(_ value: Any?) -> Bool? {
        guard let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else { return nil }
        return number.boolValue
    }

    private static func code(_ value: Any?) -> Int? {
        if let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            return Int(number.stringValue)
        }
        if let text = value as? String, text.utf8.count <= 12 { return Int(text) }
        return nil
    }

    private static func hasValue(_ value: Any?) -> Bool {
        guard let value, !(value is NSNull) else { return false }
        if let string = value as? String { return !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return true
    }

    private static func urlHost(_ value: Any?) -> String? {
        guard let text = value as? String, text.utf8.count <= 8192,
              let parts = URLComponents(string: text), parts.scheme?.lowercased() == "https",
              parts.password == nil, parts.user == nil,
              let host = parts.host, !host.isEmpty, host.utf8.count <= 253 else { return nil }
        return host
    }
}
#endif
