import Foundation
import StoreKit
import CryptoKit

@MainActor
final class LunmiBusinessPurchases {
    struct Order: Codable {
        let code: String
        let productID: String
        let scope: String
        let accountToken: UUID
        var transactionID: UInt64?
        var confirmed = false
    }

    enum Status: String {
        case verified, pending, cancelled, failed
    }

    private enum ReceiptError: Error, Equatable {
        case unavailable
        case missingReceipt
        case rejected(Int)
        case missingConfirmation
    }

    var onResult: ((Order, Status, String) -> Void)?

    private let endpoint = LunmiOpenResult.httpsURL(Bundle.main.object(forInfoDictionaryKey: "LunmiBusinessReceiptURL"))
    private let journal = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("LunmiBusinessOrders", isDirectory: true).appendingPathComponent("orders.json")
    private var savedOrders: [String: Order]?
    private var updatesTask: Task<Void, Never>?
    private var recoveryTask: Task<Void, Never>?
    private var retryTask: Task<Void, Never>?
    private var retries = 0
    private var verifying = Set<UInt64>()
    private var purchasing = false

    static func scope(channel: String, account: String?) -> String {
        let value = "\(channel.utf8.count):\(channel)\(account ?? "")"
        return SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func start() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard !Task.isCancelled else { return }
                await self?.complete(result)
            }
        }
        recoverPending()
    }

    func becameActive() {
        retries = 0
        recoverPending()
    }

    func recoverPending() {
        guard recoveryTask == nil, (try? orders().isEmpty) == false else { return }
        recoveryTask = Task { [weak self] in
            for await result in Transaction.unfinished {
                guard let self, !Task.isCancelled else { return }
                await self.complete(result)
            }
            self?.recoveryTask = nil
        }
    }

    func purchase(code: String, productID: String, scope: String, isCurrentSession: @escaping () -> Bool) async {
        let submitted = Order(code: code, productID: productID, scope: scope, accountToken: UUID())
        guard isCurrentSession() else { return }
        guard endpoint != nil else {
            #if DEBUG
            LunmiDebugLog.event("Receipt", "verificationSkipped", ["source": "B", "reason": "secureEndpointUnavailable"])
            #endif
            onResult?(submitted, .failed, "receiptServiceUnavailable")
            return
        }
        guard !purchasing else {
            onResult?(submitted, .pending, "purchaseInProgress")
            return
        }
        purchasing = true
        defer { purchasing = false }

        do {
            if let previous = try orders()[code] {
                guard previous.scope == scope, previous.productID == productID else {
                    onResult?(submitted, .failed, "orderMismatch")
                    return
                }
                if previous.confirmed {
                    onResult?(previous, .verified, "confirmed")
                    return
                }
                // 同一订单再次点击时只找之前的 Apple 交易并补验，避免再次扣款。
                for await result in Transaction.unfinished {
                    guard isCurrentSession() else { return }
                    if result.unsafePayloadValue.appAccountToken == previous.accountToken {
                        await complete(result, canRefreshReceipt: isCurrentSession)
                        return
                    }
                }
                onResult?(previous, .pending, "approvalPending")
                return
            }

            guard AppStore.canMakePayments,
                  let product = try await Product.products(for: [productID]).first,
                  product.id == productID, product.type == .consumable else {
                onResult?(submitted, .failed, "productUnavailable")
                return
            }
            guard isCurrentSession() else { return }
            try save(submitted)
            // 先将订单及独立的 StoreKit 绑定 UUID 落盘，再拉起付款。
            do {
                switch try await product.purchase(options: [.appAccountToken(submitted.accountToken)]) {
                case .success(let result):
                    await complete(result, canRefreshReceipt: isCurrentSession)
                case .pending:
                    onResult?(submitted, .pending, "approvalPending")
                case .userCancelled:
                    try remove(submitted)
                    onResult?(submitted, .cancelled, "userCancelled")
                @unknown default:
                    onResult?(submitted, .pending, "verificationPending")
                }
            } catch {
                // 付款可能已经提交，保留关联等待 StoreKit 更新。
                onResult?(submitted, .pending, "verificationPending")
            }
        } catch {
            onResult?(submitted, .failed, "purchaseUnavailable")
        }
    }

    private func complete(_ result: VerificationResult<Transaction>, canRefreshReceipt: (() -> Bool)? = nil) async {
        let transaction = result.unsafePayloadValue
        guard let token = transaction.appAccountToken, let allOrders = try? orders(),
              var order = allOrders.values.first(where: { $0.accountToken == token }),
              order.productID == transaction.productID,
              order.transactionID == nil || order.transactionID == transaction.id else { return }
        guard case .verified = result, transaction.productType == .consumable,
              transaction.revocationDate == nil, transaction.purchasedQuantity == 1 else {
            onResult?(order, .pending, "verificationPending")
            return
        }
        // Xcode 本地 StoreKit 交易不能提交给实际验单服务。
        let issuedByApple: Bool
        if #available(iOS 16.0, macOS 13.0, *) {
            issuedByApple = transaction.environment == .production || transaction.environment == .sandbox
        } else {
            issuedByApple = ["production", "sandbox"].contains(transaction.environmentStringRepresentation.lowercased())
        }
        guard issuedByApple else {
            onResult?(order, .pending, "verificationPending")
            return
        }
        guard verifying.insert(transaction.id).inserted else { return }
        defer { verifying.remove(transaction.id) }

        do {
            if !order.confirmed {
                order.transactionID = transaction.id
                try save(order)
                do {
                    try await verify(order, transactionID: transaction.id)
                } catch let error as ReceiptError {
                    guard canRefreshReceipt?() == true, error == .missingReceipt || error == .rejected(400) else { throw error }
                    // App Store 同步可能要求登录，只能由用户发起购买或重试时触发。
                    try await AppStore.sync()
                    try await verify(order, transactionID: transaction.id)
                }
                order.confirmed = true
                try save(order)
            }
            await transaction.finish()
            onResult?(order, .verified, "confirmed")
        } catch {
            onResult?(order, .pending, "verificationPending")
            if error is URLError { scheduleRetry() }
            if case .rejected(let status)? = error as? ReceiptError, status == 429 || (500...599).contains(status) {
                scheduleRetry()
            }
        }
    }

    private func verify(_ order: Order, transactionID: UInt64) async throws {
        guard let endpoint else { throw ReceiptError.unavailable }
        guard let path = Bundle.main.appStoreReceiptURL, let receipt = try? Data(contentsOf: path),
              !receipt.isEmpty else { throw ReceiptError.missingReceipt }
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONEncoder().encode([
            "endrilVolute": String(transactionID),
            "calcitePerihelionAestival": receipt.base64EncodedString(),
            "journeyInterludeFolding": order.code
        ])

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request, delegate: LunmiNoRedirect())
        } catch {
            #if DEBUG
            LunmiDebugLog.transportFailure("Receipt", source: "B", error: error)
            #endif
            throw error
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        let acknowledged = Self.isDeliveryConfirmed(status: status, body: data) && response.url == endpoint
        #if DEBUG
        LunmiDebugLog.event("Receipt", "verificationResponse", [
            "source": "B", "httpStatus": status, "bytes": data.count, "confirmed": acknowledged
        ])
        #endif
        guard status == 200, response.url == endpoint else { throw ReceiptError.rejected(status) }
        guard acknowledged else { throw ReceiptError.missingConfirmation }
    }

    static func isDeliveryConfirmed(status: Int, body: Data) -> Bool {
        guard status == 200, body.count <= 1_048_576,
              let object = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] else { return false }
        return object.isEmpty
    }

    private func scheduleRetry() {
        guard retryTask == nil, retries < 2 else { return }
        retries += 1
        let delay: UInt64 = retries == 1 ? 5_000_000_000 : 15_000_000_000
        retryTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: delay)
            guard let self, !Task.isCancelled else { return }
            self.retryTask = nil
            self.recoverPending()
        }
    }

    private func orders() throws -> [String: Order] {
        if let savedOrders { return savedOrders }
        do {
            let data = try Data(contentsOf: journal)
            let orders = try JSONDecoder().decode([String: Order].self, from: data)
            savedOrders = orders
            return orders
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            savedOrders = [:]
            return [:]
        }
    }

    private func save(_ order: Order) throws {
        var next = try orders()
        next[order.code] = order
        try persist(next)
    }

    private func remove(_ order: Order) throws {
        var next = try orders()
        guard let previous = next[order.code], previous.accountToken == order.accountToken,
              previous.transactionID == nil else { return }
        next.removeValue(forKey: order.code)
        try persist(next)
    }

    private func persist(_ orders: [String: Order]) throws {
        var directory = journal.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try directory.setResourceValues(attributes)
        try JSONEncoder().encode(orders).write(to: journal, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        savedOrders = orders
    }

    deinit {
        updatesTask?.cancel()
        recoveryTask?.cancel()
        retryTask?.cancel()
    }
}
