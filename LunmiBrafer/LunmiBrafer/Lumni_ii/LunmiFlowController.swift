import UIKit
import UserNotifications

enum LunmiLegacyEntry {
    case resume
    case login(email: String, password: String)
    case registration(email: String, password: String, nickname: String)

    var arguments: [String: Any] {
        switch self {
        case .resume:
            return ["mode": "resume"]
        case .login(let email, let password):
            return ["mode": "login", "email": email, "password": password]
        case .registration(let email, let password, let nickname):
            return ["mode": "register", "email": email, "password": password, "nickname": nickname]
        }
    }
}

@MainActor
final class LunmiFlowController: UIViewController {
    private var activeController: UIViewController?
    private var startupTask: Task<Void, Never>?
    private var businessTask: Task<Void, Never>?
    private var routeID = UUID()
    private var identity: LunmiDeviceIdentity?
    private var pushToken: String?
    private var startupPushToken: String?
    private var notificationPermissionTask: Task<Void, Never>?
    private var business: LunmiBusinessSocket?
    private var businessEntry: LunmiOpenResult?
    private var businessConfiguration: LunmiBusinessChannel?
    private var businessLookupID = UUID()
    private var businessAccount: String?
    private var submittedAccount: LunmiSubmittedAccount?
    private let businessPurchases = LunmiBusinessPurchases()
    private var pendingPurchaseResults: [String: [String: Any]] = [:]
    private let revokedLegacySessionKey = "lunmi.legacySessionRevoked"
    private let loadingOverlay = LunmiLoadingOverlay(frame: .zero)

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 23 / 255, green: 18 / 255, blue: 48 / 255, alpha: 1)
        let background = UIImageView(image: UIImage(named: "LaunchBackground"))
        background.contentMode = .scaleAspectFill
        background.clipsToBounds = true
        background.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(background)
        loadingOverlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadingOverlay)
        NSLayoutConstraint.activate([
            background.topAnchor.constraint(equalTo: view.topAnchor),
            background.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            background.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            background.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            loadingOverlay.topAnchor.constraint(equalTo: view.topAnchor),
            loadingOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            loadingOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            loadingOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(enteredBackground),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(becameActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        businessPurchases.onResult = { [weak self] order, status, reason in
            guard let self, let channel = self.businessConfiguration?.channel,
                  order.scope == LunmiBusinessPurchases.scope(channel: channel, account: self.businessAccount) else { return }
            self.pendingPurchaseResults[order.code] = [
                "event": "payResult", "azimuthalAperture": order.code, "productId": order.productID,
                "success": status == .verified, "status": status.rawValue, "reason": reason
            ]
            self.deliverPurchaseResultsIfReady()
        }
        businessPurchases.start()
        beginOpen()
    }

    func updatePushToken(_ bytes: Data) {
        guard !bytes.isEmpty else { return }
        let token = bytes.map { String(format: "%02x", Int($0)) }.joined()
        guard pushToken != token else { return }
        // 每次启动从 APNs 重新取令牌，避免使用备份或重装前的令牌。
        pushToken = token
        #if DEBUG
        LunmiDebugLog.event("Notifications", "tokenReceived")
        #endif
    }

    private func beginOpen() {
        invalidateRoute()
        replaceChild(with: nil)
        let attempt = routeID
        startupTask = Task { [weak self] in
            // 冷启动最多等 APNs 半秒。首次发出 Open 后，本次启动沿用同一份令牌。
            for _ in 0..<10 {
                guard self?.pushToken == nil, !Task.isCancelled else { break }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
            guard !Task.isCancelled, self?.routeID == attempt else { return }
            let token = self?.pushToken
            self?.startupPushToken = token
            while !Task.isCancelled {
                guard let self, self.routeID == attempt else { return }
                do {
                    let service = try self.openService()
                    let entry = try await service.open(pushToken: token)
                    try Task.checkCancellation()
                    guard self.routeID == attempt else { return }
                    self.startupTask = nil
                    self.showRemote(entry, account: nil)
                    return
                } catch {
                    guard !Task.isCancelled, self.routeID == attempt else { return }
                    // 必须等上一个请求结束后才重试；切换路由会取消等待和网络任务。
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                }
            }
        }
    }

    private func openService() throws -> LunmiOpenService {
        if let identity { return LunmiOpenService(identity: identity) }
        let loaded = try LunmiDeviceIdentity.load()
        identity = loaded
        return LunmiOpenService(identity: loaded)
    }

    private func showRegistration() {
        invalidateRoute()
        submittedAccount = nil
        guard let identity = try? openService().identity,
              let resource = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "New_login_dist"),
              var parts = URLComponents(url: resource, resolvingAgainstBaseURL: false) else {
            showError("Unable to open registration.", retry: { [weak self] in self?.showRegistration() })
            return
        }
        parts.queryItems = [
            URLQueryItem(name: "appId", value: LunmiDeviceIdentity.appID),
            URLQueryItem(name: "appVersion", value: identity.appVersion),
            URLQueryItem(name: "deviceId", value: identity.deviceID),
            URLQueryItem(name: "lang", value: LeafTerracotta.ovateBezierSapling())
        ]
        if let startupPushToken { parts.queryItems?.append(URLQueryItem(name: "pushToken", value: startupPushToken)) }
        parts.fragment = "/"
        guard let url = parts.url else { return }
        let page = LunmiEntryWebView(registration: url)
        page.onRegistrationResult = { [weak self, weak page] entry, account in
            guard let self, let page, self.activeController === page else { return }
            self.submittedAccount = account
            self.showRemote(entry, account: account?.identifier, fromRegistration: true)
        }
        replaceChild(with: page)
    }

    private func showRemote(_ entry: LunmiOpenResult, account: String?, fromRegistration: Bool = false) {
        invalidateRoute()
        let page = LunmiEntryWebView(remote: entry)
        page.onOnboarding = { [weak self, weak page] action in
            guard let self, let page, self.activeController === page, self.business == nil else { return }
            switch action {
            case .welcome: self.showRegistration()
            case .community: self.acceptCommunityRules(entry: entry, account: account, fromRegistration: fromRegistration)
            }
        }
        page.onReady = { [weak self, weak page] in
            guard let self, let page, self.activeController === page else { return }
            self.startBusinessIfNeeded()
            self.requestNotificationsIfReady()
            self.deliverPurchaseResultsIfReady()
        }
        if LunmiOnboardingPage.identified(by: entry.url) == nil {
            businessEntry = entry
            businessAccount = account
        }
        replaceChild(with: page)
        startBusinessIfNeeded()
    }

    private func acceptCommunityRules(entry: LunmiOpenResult, account: String?, fromRegistration: Bool) {
        let authentication: LunmiLegacyEntry
        switch submittedAccount {
        case .login(let email, let password):
            authentication = .login(email: email, password: password)
        case .registration:
            // 仅活体交付包没有用户密码。缺少 A 包绑定契约时不能伪造账号或会话。
            showError("Unable to finish setting up your Lunmi account.", retry: { [weak self] in self?.showRegistration() })
            return
        case nil:
            guard !fromRegistration, !UserDefaults.standard.bool(forKey: revokedLegacySessionKey) else {
                showRegistration()
                return
            }
            authentication = .resume
        }
        showLegacy(authentication, entry: entry, account: account)
    }

    private func showLegacy(_ authentication: LunmiLegacyEntry, entry: LunmiOpenResult, account: String?) {
        invalidateRoute()
        submittedAccount = nil
        let page = ScarletEquanimousWesterly()
        page.lunmiLegacyEntry = authentication
        page.onLunmiReturnToLogin = { [weak self, weak page] in
            guard let self, let page, self.activeController === page else { return }
            UserDefaults.standard.set(true, forKey: self.revokedLegacySessionKey)
            self.showRegistration()
        }
        page.onLunmiAccountReady = { [weak self, weak page] in
            guard let self, let page, self.activeController === page else { return }
            UserDefaults.standard.removeObject(forKey: self.revokedLegacySessionKey)
        }
        page.onLunmiAccountFailure = { [weak self, weak page] in
            guard let self, let page, self.activeController === page else { return }
            self.showRemote(entry, account: account, fromRegistration: true)
            self.showError("Unable to sign in. Please check your account details and try again.",
                           retry: { [weak self] in self?.showRegistration() })
        }
        replaceChild(with: page)
    }

    private func startBusinessIfNeeded() {
        guard businessTask == nil, business == nil, let entry = businessEntry,
              let page = activeController as? LunmiEntryWebView, page.isReady, page.onboardingPage == nil,
              UIApplication.shared.applicationState != .background else { return }
        let flow = routeID
        let lookup = UUID()
        businessLookupID = lookup
        businessTask = Task { [weak self, weak page] in
            guard let self, let page else { return }
            defer {
                if self.businessLookupID == lookup { self.businessTask = nil }
            }
            do {
                let configuration: LunmiBusinessChannel
                if let previous = self.businessConfiguration {
                    configuration = previous
                } else {
                    guard let initial = try await LunmiBusinessChannel.resolve(entry) else { return }
                    configuration = initial
                }
                try Task.checkCancellation()
                guard self.routeID == flow, self.businessLookupID == lookup,
                      self.activeController === page, page.isReady, page.onboardingPage == nil else { return }
                self.startBusinessSocket(configuration, entry: entry, page: page)
            } catch {
                // 没有有效业务配置时页面仍可浏览；连接权限不能由页面自报。
                return
            }
        }
    }

    private func startBusinessSocket(_ configuration: LunmiBusinessChannel, entry: LunmiOpenResult, page: LunmiEntryWebView) {
        let flow = routeID
        let socket = LunmiBusinessSocket()
        businessConfiguration = configuration
        business = socket
        page.enableBusiness(origin: entry.url)
        // 已进入业务通道就不再持有上一页的邮箱密码。
        submittedAccount = nil
        socket.onSubscriptionChanged = { [weak self, weak socket] in
            guard let self, let socket, self.business === socket, socket.isSubscribed else { return }
            self.requestNotificationsIfReady()
            self.deliverPurchaseResultsIfReady()
            self.businessPurchases.recoverPending()
        }
        socket.onCredentialsUnavailable = { [weak self, weak socket] in
            guard let self, let socket, self.routeID == flow, self.business === socket else { return }
            // 仅下次冷启动或登录可以获得新配置。当前页面继续显示。
            self.businessEntry = nil
        }
        socket.onMessage = { [weak self, weak page] payload, timestamp in
            guard let self, let page, self.routeID == flow, self.activeController === page else { return }
            self.handleBusinessMessage(payload, timestamp: timestamp, page: page, origin: entry.url)
        }
        socket.start(configuration)
    }

    private func handleBusinessMessage(
        _ payload: [String: Any], timestamp: Double?, page: LunmiEntryWebView, origin: URL
    ) {
        let applicationState = UIApplication.shared.applicationState
        guard business?.isSubscribed == true, page.onboardingPage == nil, applicationState != .background else { return }
        let canHandleNativeAction = page.isReady && applicationState == .active
        switch payload["myceliumEmboss"] as? String {
        case "logout":
            guard canHandleNativeAction else { return }
            UserDefaults.standard.set(true, forKey: revokedLegacySessionKey)
            showRegistration()
        case "linkSuccessMessage":
            guard canHandleNativeAction,
                  let url = LunmiOpenResult.httpsURL(payload["url"]), LunmiOpenResult.sameOrigin(url, origin) else { return }
            if !page.navigateBusiness(to: url) { page.sendToBusinessPage(payload) }
        case "openBrowser":
            guard let data = LunmiOpenResult.object(payload["data"]),
                  let address = LunmiOpenResult.text(data["tealConcord"]), let url = URL(string: address) else { return }
            page.openBusinessExternal(url)
        case "pay":
            guard canHandleNativeAction, let timestamp, abs(Date().timeIntervalSince1970 * 1000 - timestamp) <= 120_000,
                  let data = LunmiOpenResult.object(payload["data"]),
                  let code = LunmiOpenResult.text(data["azimuthalAperture"]), code.utf8.count <= 256,
                  let productID = LunmiOpenResult.text(data["muslinMoor"]), productID.utf8.count <= 256,
                  let socket = business, let channel = businessConfiguration?.channel else { return }
            let scope = LunmiBusinessPurchases.scope(channel: channel, account: businessAccount)
            let flow = routeID
            Task { [weak self, weak page, weak socket] in
                guard let self else { return }
                await self.businessPurchases.purchase(code: code, productID: productID, scope: scope) {
                    guard let page, let socket else { return false }
                    return self.routeID == flow && self.activeController === page && self.business === socket &&
                        socket.isSubscribed && page.isReady && page.onboardingPage == nil &&
                        UIApplication.shared.applicationState == .active
                }
            }
        default:
            // iOS 权限弹窗会让 App 暂时失去焦点，仍需向 B 页转交普通通话信令。
            page.sendToBusinessPage(payload)
        }
    }

    private func deliverPurchaseResultsIfReady() {
        guard !pendingPurchaseResults.isEmpty, business?.isSubscribed == true,
              let page = activeController as? LunmiEntryWebView, page.isReady, page.onboardingPage == nil,
              UIApplication.shared.applicationState == .active else { return }
        let results = pendingPurchaseResults.values
        pendingPurchaseResults.removeAll()
        for result in results {
            page.sendToBusinessPage(result)
            if result["reason"] as? String == "receiptServiceUnavailable" {
                showError("Purchases are currently unavailable.")
            }
        }
    }

    private func requestNotificationsIfReady() {
        guard notificationPermissionTask == nil, business?.isSubscribed == true,
              let page = activeController as? LunmiEntryWebView, page.isReady, page.onboardingPage == nil,
              page.presentedViewController == nil,
              UIApplication.shared.applicationState == .active else { return }
        let flow = routeID
        notificationPermissionTask = Task { [weak self, weak page] in
            guard let self else { return }
            defer {
                self.notificationPermissionTask = nil
                if self.routeID != flow { self.requestNotificationsIfReady() }
            }
            let center = UNUserNotificationCenter.current()
            let status = await center.notificationSettings().authorizationStatus
            guard status == .notDetermined, let page, self.routeID == flow,
                  self.activeController === page, page.isReady, page.onboardingPage == nil, page.presentedViewController == nil,
                  self.business?.isSubscribed == true, UIApplication.shared.applicationState == .active else { return }
            do {
                let allowed = try await center.requestAuthorization(options: [.alert, .badge, .sound])
                if allowed, self.pushToken == nil { UIApplication.shared.registerForRemoteNotifications() }
                #if DEBUG
                LunmiDebugLog.event("Notifications", "authorizationRequested", ["allowed": allowed])
                #endif
            } catch {
                #if DEBUG
                LunmiDebugLog.event("Notifications", "authorizationFailed", ["errorCode": (error as NSError).code])
                #endif
            }
        }
    }

    @objc private func enteredBackground() {
        businessLookupID = UUID()
        businessTask?.cancel()
        businessTask = nil
        business?.stop()
        business = nil
    }

    @objc private func becameActive() {
        businessPurchases.becameActive()
        startBusinessIfNeeded()
        requestNotificationsIfReady()
        deliverPurchaseResultsIfReady()
    }

    private func invalidateRoute() {
        routeID = UUID()
        businessLookupID = UUID()
        startupTask?.cancel()
        startupTask = nil
        pendingPurchaseResults.removeAll()
        businessTask?.cancel()
        businessTask = nil
        business?.stop()
        business = nil
        businessEntry = nil
        businessConfiguration = nil
        businessAccount = nil
    }

    private func replaceChild(with controller: UIViewController?) {
        loadingOverlay.show(over: activeController?.viewIfLoaded?.snapshotView(afterScreenUpdates: false))
        if let old = activeController {
            (old as? LunmiEntryWebView)?.stop()
            old.willMove(toParent: nil)
            old.view.removeFromSuperview()
            old.removeFromParent()
        }
        activeController = controller
        guard let controller else { return }
        let updateLoading: (LunmiLoadState) -> Void = { [weak self, weak controller] state in
            guard let self, let controller, self.activeController === controller else { return }
            switch state {
            case .loading:
                self.loadingOverlay.show(over: controller.viewIfLoaded?.snapshotView(afterScreenUpdates: false))
            case .ready:
                controller.view.accessibilityElementsHidden = false
                self.loadingOverlay.dismiss()
            case .failed(let message, let retry):
                self.loadingOverlay.showError(message, retry: retry)
            }
        }
        if let entry = controller as? LunmiEntryWebView { entry.onLoadingChanged = updateLoading }
        if let legacy = controller as? ScarletEquanimousWesterly { legacy.onLunmiLoadingChanged = updateLoading }
        addChild(controller)
        controller.view.accessibilityElementsHidden = true
        controller.view.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(controller.view, belowSubview: loadingOverlay)
        NSLayoutConstraint.activate([
            controller.view.topAnchor.constraint(equalTo: view.topAnchor),
            controller.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            controller.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controller.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        controller.didMove(toParent: self)
    }

    private func showError(_ message: String, retry: (() -> Void)? = nil) {
        let controller = activeController ?? self
        guard controller.presentedViewController == nil else { return }
        let alert = UIAlertController(title: nil, message: LeafTerracotta.thalwegDreamingMotion(message), preferredStyle: .alert)
        let action = retry == nil ? "OK" : "Retry"
        alert.addAction(UIAlertAction(title: LeafTerracotta.thalwegDreamingMotion(action), style: .default) { _ in retry?() })
        controller.present(alert, animated: true)
    }
}
