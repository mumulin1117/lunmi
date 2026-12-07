import UIKit
import WebKit
import SafariServices
import AVFoundation

enum LunmiOnboardingPage: Equatable {
    case welcome
    case community

    static func identified(by url: URL) -> Self? {
        let keys = [("LunmiWelcomePageURL", Self.welcome), ("LunmiCommunityPageURL", Self.community)]
        for (key, page) in keys {
            guard let configured = LunmiOpenResult.httpsURL(Bundle.main.object(forInfoDictionaryKey: key)) else { continue }
            if LunmiOpenResult.sameDocument(url, configured) { return page }
        }
        return nil
    }

    init?(handler: String, body: Any) {
        guard let data = body as? [String: Any], data.count == 2,
              let source = LunmiOpenResult.text(data["source"]),
              let action = LunmiOpenResult.text(data["action"])?.lowercased() else { return nil }
        switch handler {
        case "lunmiWelcome" where source == "lunmiWelcome" && ["sure", "continue"].contains(action):
            self = .welcome
        case "lunmiCommunityRules", "havraCommunityRules":
            guard source == "lunmiCommunity", ["sure", "iknow", "i know"].contains(action) else { return nil }
            self = .community
        default:
            return nil
        }
    }
}

enum LunmiSubmittedAccount {
    case login(email: String, password: String)
    case registration(nickname: String)

    var identifier: String {
        switch self {
        case .login(let email, _): return email
        case .registration(let nickname): return nickname
        }
    }

    init?(_ value: Any?) {
        guard let fields = value as? [String: Any] else { return nil }
        switch fields["operation"] as? String {
        case "login":
            guard let email = LunmiOpenResult.text(fields["email"]), email.utf8.count <= 254,
                  let password = LunmiOpenResult.text(fields["password"]), password.utf8.count <= 1024,
                  email.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil else { return nil }
            self = .login(email: email.lowercased(), password: password)
        case "register":
            guard let nickname = LunmiOpenResult.text(fields["nickname"]), nickname.utf8.count <= 128 else { return nil }
            self = .registration(nickname: nickname)
        default:
            return nil
        }
    }
}

@MainActor
final class LunmiEntryWebView: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private final class MessageForwarder: NSObject, WKScriptMessageHandler {
        weak var target: LunmiEntryWebView?

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            target?.receive(message)
        }
    }

    private enum Mode {
        case registration(URL)
        case remote(LunmiOpenResult)

        var url: URL {
            switch self {
            case .registration(let url): return url
            case .remote(let entry): return entry.url
            }
        }
    }

    private var mode: Mode
    private let identityWorld = WKContentWorld.world(name: "LunmiRegistrationIdentity")
    private var webView: WKWebView!
    private var mainNavigation: WKNavigation?
    private var remoteDocumentURL: URL?
    private var businessOrigin: URL?
    private var businessDocumentID: String?
    private var pendingBusinessMessages: [[String: Any]] = []
    private var mediaAuthorizationTask: Task<Void, Never>?
    #if DEBUG
    private var mediaStateObservations: [NSKeyValueObservation] = []
    #endif
    private var navigationTimeout: Task<Void, Never>?
    private var isReadingHandoff = false
    private var hasAcceptedOnboarding = false
    private var navigationID = UUID()
    private(set) var isReady = false
    private(set) var onboardingPage: LunmiOnboardingPage?

    var onReady: (() -> Void)?
    var onLoadingChanged: ((LunmiLoadState) -> Void)?
    var onOnboarding: ((LunmiOnboardingPage) -> Void)?
    var onRegistrationResult: ((LunmiOpenResult, LunmiSubmittedAccount?) -> Void)?

    init(registration url: URL) {
        mode = .registration(url)
        super.init(nibName: nil, bundle: nil)
    }

    init(remote entry: LunmiOpenResult) {
        mode = .remote(entry)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 23 / 255, green: 18 / 255, blue: 48 / 255, alpha: 1)
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let manager = configuration.userContentController
        let forwarder = MessageForwarder()
        forwarder.target = self
        switch mode {
        case .registration:
            manager.add(forwarder, name: "openUrl")
            manager.addUserScript(WKUserScript(source: Self.captureSubmittedAccount, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: identityWorld))
            manager.addUserScript(WKUserScript(source: Self.observeRegistrationResponse, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            #if DEBUG
            manager.add(forwarder, name: "lunmiDebugOpen")
            manager.addUserScript(WKUserScript(source: Self.registrationOpenLogging, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            #endif
        case .remote:
            configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
            // 远程引导页只接收当前语言，不修改 Open 返回的地址及查询参数。
            let language = LeafTerracotta.ovateBezierSapling()
            let source = """
            window.LunmiNativeConfiguration ??= Object.freeze({
              APP_LANGUAGE_PREFERENCE: "\(language)"
            });
            """
            manager.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            manager.addUserScript(WKUserScript(source: """
            Object.defineProperty(window, 'LunmiBusinessDocumentID', {
              value: Array.from(crypto.getRandomValues(new Uint32Array(4))).join('-')
            });
            """, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            for name in ["lunmiWelcome", "lunmiCommunityRules", "havraCommunityRules"] {
                manager.add(forwarder, name: name)
            }
        }
        webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        webView.underPageBackgroundColor = view.backgroundColor
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        loadPage()
    }

    private func loadPage() {
        prepareNavigation()
        switch mode {
        case .registration(let url):
            mainNavigation = webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        case .remote(let entry):
            mainNavigation = webView.load(URLRequest(url: entry.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30))
        }
        if mainNavigation == nil { showRetry() }
    }

    private func prepareNavigation() {
        navigationID = UUID()
        remoteDocumentURL = nil
        businessDocumentID = nil
        pendingBusinessMessages.removeAll()
        navigationTimeout?.cancel()
        isReady = false
        onboardingPage = nil
        isReadingHandoff = false
        hasAcceptedOnboarding = false
        // 主文档切换时由 WebKit 清理旧流，避免停止采集的异步操作影响新通话页。
        onLoadingChanged?(.loading)
        #if DEBUG
        logNavigation("load")
        #endif
        let id = navigationID
        navigationTimeout = Task { [weak self] in
            // 被取消的导航和卡住的网页脚本不一定会回调，原生负责给出重试入口。
            try? await Task.sleep(nanoseconds: 32_000_000_000)
            guard !Task.isCancelled, let self, self.navigationID == id, !self.isReady else { return }
            #if DEBUG
            self.logNavigation("timeout")
            #endif
            self.showRetry()
        }
    }

    func stop() {
        navigationID = UUID()
        mainNavigation = nil
        navigationTimeout?.cancel()
        navigationTimeout = nil
        isReady = false
        guard let webView else { return }
        stopMediaCapture()
        #if DEBUG
        mediaStateObservations.removeAll()
        #endif
        businessOrigin = nil
        businessDocumentID = nil
        pendingBusinessMessages.removeAll()
        webView.stopLoading()
        webView.configuration.userContentController.removeAllScriptMessageHandlers()
        webView.configuration.userContentController.removeAllUserScripts()
    }

    func enableBusiness(origin: URL) {
        guard case .remote = mode, isReady, onboardingPage == nil,
              LunmiOpenResult.sameOrigin(webView.url, origin) else { return }
        businessOrigin = origin
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = false
        webView.scrollView.keyboardDismissMode = .interactive
        webView.scrollView.bounces = true
        #if DEBUG
        if mediaStateObservations.isEmpty {
            mediaStateObservations = [
                webView.observe(\.cameraCaptureState, options: .new) { _, change in
                    guard let state = change.newValue else { return }
                    LunmiDebugLog.event("Media", "captureState", ["device": "camera", "state": state.rawValue])
                },
                webView.observe(\.microphoneCaptureState, options: .new) { _, change in
                    guard let state = change.newValue else { return }
                    LunmiDebugLog.event("Media", "captureState", ["device": "microphone", "state": state.rawValue])
                }
            ]
        }
        #endif
    }

    private func stopMediaCapture() {
        guard businessOrigin != nil, let webView else { return }
        if webView.cameraCaptureState != .none { webView.setCameraCaptureState(.none, completionHandler: nil) }
        if webView.microphoneCaptureState != .none { webView.setMicrophoneCaptureState(.none, completionHandler: nil) }
    }

    func openBusinessExternal(_ target: URL) {
        guard isReady, onboardingPage == nil, let businessOrigin,
              LunmiOpenResult.sameOrigin(webView.url, businessOrigin),
              UIApplication.shared.applicationState == .active,
              presentedViewController == nil else { return }
        if let url = LunmiOpenResult.httpsURL(target.absoluteString) {
            stopMediaCapture()
            present(SFSafariViewController(url: url), animated: true)
            return
        }
        guard let parts = URLComponents(url: target, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "itms-apps", parts.user == nil, parts.password == nil,
              parts.port == nil, let host = parts.host?.lowercased(),
              ["apps.apple.com", "itunes.apple.com"].contains(host) else { return }
        stopMediaCapture()
        UIApplication.shared.open(target)
    }

    @discardableResult
    func navigateBusiness(to url: URL) -> Bool {
        guard case .remote(var entry) = mode, let businessOrigin, LunmiOpenResult.sameOrigin(url, businessOrigin),
              LunmiOnboardingPage.identified(by: url) == nil,
              !LunmiOpenResult.sameDocument(url, entry.url),
              !LunmiOpenResult.sameDocument(remoteDocumentURL, url),
              !LunmiOpenResult.sameDocument(webView.url, url) else { return false }
        entry.url = url
        mode = .remote(entry)
        loadPage()
        return true
    }

    func sendToBusinessPage(_ payload: [String: Any]) {
        guard let businessOrigin, JSONSerialization.isValidJSONObject(payload) else { return }
        if !isReady {
            // 通话信令可能先于新文档的脚本到达，只排队给当前这次加载。
            guard navigationTimeout != nil else { return }
            if pendingBusinessMessages.count == 24 { pendingBusinessMessages.removeFirst() }
            pendingBusinessMessages.append(payload)
            return
        }
        guard let businessDocumentID, LunmiOpenResult.sameOrigin(webView.url, businessOrigin) else { return }
        webView.callAsyncJavaScript(
            """
            if (window.LunmiBusinessDocumentID === documentID) {
              window.dispatchEvent(new MessageEvent('message', { data: payload }));
            }
            """,
            arguments: ["payload": payload, "documentID": businessDocumentID], in: nil, in: .page, completionHandler: nil
        )
    }

    private func receive(_ message: WKScriptMessage) {
        guard message.webView === webView, message.frameInfo.isMainFrame,
              LunmiOpenResult.sameDocument(message.frameInfo.request.url, mode.url),
              LunmiOpenResult.sameDocument(webView.url, mode.url) else { return }
        switch mode {
        case .registration:
            #if DEBUG
            if message.name == "lunmiDebugOpen" {
                LunmiDebugLog.registrationOpenEvent(message.body)
                return
            }
            #endif
            guard message.name == "openUrl", let url = LunmiOpenResult.httpsURL(message.body), !isReadingHandoff else { return }
            readHandoff(url)
        case .remote(let entry):
            // 已确认的 B 页不接受引导消息。媒体由 WebKit 的系统权限回调处理。
            guard businessOrigin == nil, !hasAcceptedOnboarding,
                  let action = LunmiOnboardingPage(handler: message.name, body: message.body) else { return }
            if let knownPage = onboardingPage ?? LunmiOnboardingPage.identified(by: entry.url) {
                guard knownPage == action else { return }
            } else {
                // 已明确带业务配置的 H5 不能声明自己是引导页。
                guard !entry.hasBusinessFields else { return }
            }
            hasAcceptedOnboarding = true
            onOnboarding?(action)
        }
    }

    private func readHandoff(_ url: URL) {
        isReadingHandoff = true
        let currentNavigation = navigationID
        Task { [weak self] in
            guard let self else { return }
            defer {
                if self.navigationID == currentNavigation { self.isReadingHandoff = false }
            }
            do {
                let reply = try await webView.callAsyncJavaScript(
                    "return window.lunmiReadRegistrationResult(target);",
                    arguments: ["target": url.absoluteString], in: nil, contentWorld: .page
                )
                guard navigationID == currentNavigation, let response = reply as? [String: Any] else {
                    throw LunmiOpenError.invalidResponse
                }
                let entry = try LunmiOpenResult(response)
                guard entry.url == url else { throw LunmiOpenError.invalidResponse }
                let fields = try await webView.callAsyncJavaScript(
                    "return window.lunmiTakeSubmittedAccount();",
                    arguments: [:], in: nil, contentWorld: identityWorld
                )
                guard navigationID == currentNavigation else { return }
                onRegistrationResult?(entry, LunmiSubmittedAccount(fields))
            } catch {
                guard navigationID == currentNavigation else { return }
                showRetry()
            }
        }
    }

    #if DEBUG
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        logNavigation("commit", ["isMainNavigation": navigation === mainNavigation])
    }
    #endif

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard let navigation, navigation !== mainNavigation, businessOrigin != nil else { return }
        // 用户在 B 页点击链接或返回时，WebKit 会创建新的主导航。
        mainNavigation = navigation
        prepareNavigation()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let documentURL = remoteDocumentURL ?? mode.url
        #if DEBUG
        logNavigation("finish", [
            "isMainNavigation": navigation === mainNavigation,
            "isExpectedDocument": LunmiOpenResult.sameDocument(webView.url, documentURL),
            "isSameOrigin": LunmiOpenResult.sameOrigin(webView.url, documentURL)
        ])
        #endif
        guard let navigation, navigation === mainNavigation else { return }
        guard case .remote(let entry) = mode else {
            guard LunmiOpenResult.sameDocument(webView.url, documentURL) else { showRetry(); return }
            finishNavigation()
            return
        }
        // 完成的是同一次主导航。H5 可用 History API 修改当前地址，文档仍来自已校验的同源响应。
        // B 页返回到 WebKit 的页面缓存时，可能没有新的 HTTP 响应回调。
        guard let trustedURL = remoteDocumentURL ?? businessOrigin,
              let currentURL = webView.url, LunmiOpenResult.sameOrigin(currentURL, trustedURL) else {
            showRetry()
            return
        }
        if remoteDocumentURL == nil { remoteDocumentURL = currentURL }
        if businessOrigin == nil {
            onboardingPage = LunmiOnboardingPage.identified(by: entry.url)
        }
        if onboardingPage != nil { finishNavigation(); return }
        let id = navigationID
        // 读取当前已加载页面的标记，避免引导页携带普通长令牌时提前启动 B 通道。
        // 标记只抑制业务连接，不能单独触发页面切换或授予原生权限。
        webView.evaluateJavaScript("""
        (() => {
          const documentID = window.LunmiBusinessDocumentID;
          if (document.querySelector('button#confirm')) {
            if (document.querySelector('h1#welcome-title')) return {documentID, page: 'welcome'};
            if (document.querySelector('h1#rules-title')) return {documentID, page: 'community'};
          }
          return {documentID};
        })();
        """) { [weak self] result, _ in
            guard let self, self.navigationID == id else { return }
            let document = result as? [String: Any]
            self.businessDocumentID = document?["documentID"] as? String
            if self.businessOrigin == nil {
                if document?["page"] as? String == "welcome" { self.onboardingPage = .welcome }
                if document?["page"] as? String == "community" { self.onboardingPage = .community }
            }
            self.finishNavigation()
        }
    }

    private func finishNavigation() {
        let id = navigationID
        // 等新文档绘制后再撤掉启动背景，避免中间露出空白 WebView。
        webView.callAsyncJavaScript("""
        await new Promise(resolve => {
          const afterPaint = () => requestAnimationFrame(() => requestAnimationFrame(resolve));
          (document.fonts?.ready ?? Promise.resolve()).then(afterPaint, afterPaint);
          setTimeout(resolve, 250);
        });
        return true;
        """, arguments: [:], in: nil, in: .page) { [weak self] _ in
            guard let self, self.navigationID == id else { return }
            self.navigationTimeout?.cancel()
            self.navigationTimeout = nil
            self.isReady = true
            #if DEBUG
            self.logNavigation("ready", ["isOnboarding": self.onboardingPage != nil])
            #endif
            let messages = self.pendingBusinessMessages
            self.pendingBusinessMessages.removeAll()
            for message in messages { self.sendToBusinessPage(message) }
            self.onLoadingChanged?(.ready)
            self.onReady?()
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard let navigation, navigation === mainNavigation else { return }
        #if DEBUG
        logNavigation("navigationFailed", ["errorCode": (error as NSError).code])
        #endif
        if (error as NSError).code != NSURLErrorCancelled { showRetry() }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard let navigation, navigation === mainNavigation else { return }
        #if DEBUG
        logNavigation("provisionalNavigationFailed", ["errorCode": (error as NSError).code])
        #endif
        if (error as NSError).code != NSURLErrorCancelled { showRetry() }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        #if DEBUG
        logNavigation("contentProcessTerminated")
        #endif
        showRetry()
    }

    private func showRetry() {
        navigationID = UUID()
        mainNavigation = nil
        navigationTimeout?.cancel()
        navigationTimeout = nil
        isReady = false
        businessDocumentID = nil
        pendingBusinessMessages.removeAll()
        stopMediaCapture()
        webView.stopLoading()
        webView.isHidden = true
        onLoadingChanged?(.failed(message: "Lunmi could not be loaded. Please try again.", retry: { [weak self] in
            self?.loadPage()
        }))
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let target = action.request.url, !action.shouldPerformDownload else {
            decisionHandler(.cancel)
            return
        }
        if action.targetFrame?.isMainFrame == false {
            var canLoadFrame = false
            if businessOrigin != nil {
                canLoadFrame = LunmiOpenResult.httpsURL(target.absoluteString) != nil || target.absoluteString == "about:blank"
            } else if case .remote(let entry) = mode, entry.tokenData != nil, onboardingPage == nil {
                // 首次加载时先容纳同源通话组件，媒体仍需等原生确认 B 通道。
                canLoadFrame = LunmiOpenResult.sameOrigin(target, entry.url) || target.absoluteString == "about:blank"
            }
            decisionHandler(canLoadFrame ? .allow : .cancel)
            return
        }
        if let businessOrigin {
            if action.targetFrame?.isMainFrame == true, LunmiOpenResult.sameOrigin(target, businessOrigin) {
                webView.isHidden = false
                decisionHandler(.allow)
                return
            }
            let isUserLink = isReady && action.navigationType == .linkActivated && action.sourceFrame.isMainFrame &&
                LunmiOpenResult.sameOrigin(action.sourceFrame.request.url, businessOrigin)
            if action.targetFrame == nil, isUserLink {
                // 新窗口统一由 WKUIDelegate 处理，避免同时打开两次。
                decisionHandler(.allow)
                return
            }
            decisionHandler(.cancel)
            if isUserLink { openBusinessExternal(target) }
            else if !isReady, mainNavigation != nil, remoteDocumentURL == nil { showRetry() }
            return
        }
        let documentURL = remoteDocumentURL ?? mode.url
        // 内部 hash 路由复用同一文档，不放行页面脚本触发的跨文档跳转。
        if action.targetFrame?.isMainFrame == true, LunmiOpenResult.sameDocument(target, documentURL) {
            webView.isHidden = false
            decisionHandler(.allow)
            return
        }
        if remoteDocumentURL != nil, action.targetFrame?.isMainFrame == true, action.sourceFrame.isMainFrame,
           LunmiOpenResult.sameOrigin(target, documentURL),
           LunmiOpenResult.sameDocument(action.sourceFrame.request.url, target) {
            decisionHandler(.allow)
            return
        }
        if case .remote = mode, mainNavigation != nil, remoteDocumentURL == nil,
           action.targetFrame?.isMainFrame == true, action.navigationType == .other,
           LunmiOpenResult.sameOrigin(target, mode.url) {
            // Open 指定地址的首次响应可以在同源内重定向。原生消息桥仍校验原始文档地址。
            #if DEBUG
            logNavigation("provisionalRedirectAllowed")
            #endif
            decisionHandler(.allow)
            return
        }
        #if DEBUG
        if action.targetFrame?.isMainFrame == true, action.navigationType != .linkActivated {
            logNavigation("actionBlocked", ["isSameOrigin": LunmiOpenResult.sameOrigin(target, mode.url)])
        }
        #endif
        decisionHandler(.cancel)
        if mainNavigation != nil, remoteDocumentURL == nil, !isReady,
           action.targetFrame?.isMainFrame == true, action.navigationType != .linkActivated {
            showRetry()
            return
        }
        if action.navigationType == .linkActivated, action.sourceFrame.isMainFrame,
           LunmiOpenResult.sameDocument(action.sourceFrame.request.url, documentURL) ||
               (remoteDocumentURL != nil && LunmiOpenResult.sameOrigin(action.sourceFrame.request.url, documentURL)),
           let external = LunmiOpenResult.httpsURL(target.absoluteString), presentedViewController == nil {
            present(SFSafariViewController(url: external), animated: true)
        }
    }

    func webView(
        _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction, windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let businessOrigin, isReady, action.targetFrame == nil, action.navigationType == .linkActivated,
              action.sourceFrame.isMainFrame, !action.shouldPerformDownload,
              LunmiOpenResult.sameOrigin(action.sourceFrame.request.url, businessOrigin),
              LunmiOpenResult.sameOrigin(webView.url, businessOrigin), let target = action.request.url else { return nil }
        if LunmiOpenResult.sameOrigin(target, businessOrigin) {
            webView.load(action.request)
        } else {
            openBusinessExternal(target)
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor response: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        if response.isForMainFrame, case .remote = mode {
            #if DEBUG
            var fields: [String: Any] = ["isExpectedDocument": LunmiOpenResult.sameDocument(response.response.url, mode.url)]
            fields["httpStatus"] = (response.response as? HTTPURLResponse)?.statusCode
            logNavigation("response", fields)
            #endif
            guard response.canShowMIMEType,
                  let http = response.response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode),
                  let url = http.url, LunmiOpenResult.sameOrigin(url, businessOrigin ?? mode.url),
                  remoteDocumentURL == nil || LunmiOpenResult.sameDocument(url, remoteDocumentURL ?? mode.url) else {
                decisionHandler(.cancel)
                showRetry()
                return
            }
            remoteDocumentURL = url
        }
        decisionHandler(.allow)
    }

    #if DEBUG
    private func logNavigation(_ name: String, _ fields: [String: Any] = [:]) {
        var fields = fields
        switch mode {
        case .registration: fields["source"] = "registration"
        case .remote: fields["source"] = "remote"
        }
        LunmiDebugLog.event("WebView", name, fields)
    }
    #endif

    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        guard webView === self.webView else { decisionHandler(.deny); return }
        func complete(_ decision: WKPermissionDecision, reason: String) {
            #if DEBUG
            LunmiDebugLog.event("Media", "permissionDecision", [
                "type": type.rawValue, "mainFrame": frame.isMainFrame, "granted": decision == .grant, "reason": reason
            ])
            #endif
            decisionHandler(decision)
        }

        guard canCaptureCurrentMedia else {
            complete(.deny, reason: "documentUnavailable")
            return
        }

        let mediaTypes: [AVMediaType]
        switch mode {
        case .registration(let url):
            guard frame.isMainFrame, type == .camera, LunmiOpenResult.sameDocument(frame.request.url, url) else {
                complete(.deny, reason: "invalidRegistrationRequest")
                return
            }
            // 人脸认证沿用系统相机授权，避免 WebKit 再次弹出网页授权提示。
            mediaTypes = [.video]
        case .remote:
            let requestURL = frame.request.url
            let inheritedOrigin = requestURL?.absoluteString == "about:blank" || requestURL?.absoluteString == "about:srcdoc"
            guard let businessOrigin, origin.protocol.lowercased() == "https",
                  origin.host.lowercased() == businessOrigin.host?.lowercased(), origin.port == 0 || origin.port == 443,
                  LunmiOpenResult.sameOrigin(requestURL, businessOrigin) || inheritedOrigin else {
                complete(.deny, reason: "originMismatch")
                return
            }
            switch type {
            case .camera: mediaTypes = [.video]
            case .microphone: mediaTypes = [.audio]
            case .cameraAndMicrophone: mediaTypes = [.video, .audio]
            @unknown default:
                complete(.deny, reason: "unknownDevice")
                return
            }
        }
        if mediaTypes.allSatisfy({ AVCaptureDevice.authorizationStatus(for: $0) == .authorized }) {
            complete(.grant, reason: "systemAuthorized")
            return
        }

        let id = navigationID
        let previousRequest = mediaAuthorizationTask
        mediaAuthorizationTask = Task { [weak self] in
            // 合并到同一授权顺序，避免网页同时申请相机和麦克风时重复弹窗。
            await previousRequest?.value
            for mediaType in mediaTypes {
                guard let self, self.navigationID == id, self.canCaptureCurrentMedia else {
                    complete(.deny, reason: "documentChanged")
                    return
                }
                switch AVCaptureDevice.authorizationStatus(for: mediaType) {
                case .authorized:
                    continue
                case .notDetermined:
                    guard await AVCaptureDevice.requestAccess(for: mediaType) else {
                        complete(.deny, reason: "systemDenied")
                        return
                    }
                default:
                    complete(.deny, reason: "systemDenied")
                    return
                }
            }
            guard let self, self.navigationID == id, self.canCaptureCurrentMedia else {
                complete(.deny, reason: "documentChanged")
                return
            }
            let authorized = mediaTypes.allSatisfy { AVCaptureDevice.authorizationStatus(for: $0) == .authorized }
            complete(authorized ? .grant : .deny, reason: authorized ? "systemAuthorized" : "systemDenied")
        }
    }

    private var canCaptureCurrentMedia: Bool {
        guard let webView, viewIfLoaded?.window != nil, !webView.isHidden,
              presentedViewController == nil, UIApplication.shared.applicationState != .background else { return false }
        switch mode {
        case .registration(let url):
            return LunmiOpenResult.sameDocument(webView.url, url)
        case .remote:
            guard let businessOrigin, onboardingPage == nil else { return false }
            return LunmiOpenResult.sameOrigin(remoteDocumentURL, businessOrigin) && LunmiOpenResult.sameOrigin(webView.url, businessOrigin)
        }
    }

    private static let captureSubmittedAccount = """
    (() => {
      if (location.protocol !== 'file:' || !location.pathname.endsWith('/New_login_dist/index.html')) return;
      let submitted = null;
      function capture(form) {
        const submit = document.querySelector('button[type="submit"][form="' + form.id + '"]');
        if (submit?.disabled) return;
        const route = location.hash.slice(1).split('?')[0];
        if (route === '/login' && form.id === 'login-form') {
          const email = form.querySelector('input[autocomplete="username"]')?.value;
          const password = form.querySelector('input[autocomplete="current-password"]')?.value;
          if (email && password) submitted = { email, password, operation: 'login', time: Date.now() };
        } else if (route === '/register/nickname' && form.id === 'register-form') {
          const nickname = form.querySelector('input[autocomplete="nickname"]')?.value;
          if (nickname) submitted = { nickname, operation: 'register', time: Date.now() };
        }
      }
      document.addEventListener('submit', event => {
        if (event.isTrusted && event.target instanceof HTMLFormElement) capture(event.target);
      }, true);
      document.addEventListener('keydown', event => {
        if (event.isTrusted && event.key === 'Enter' && !event.repeat && !event.isComposing && event.target.form) {
          capture(event.target.form);
        }
      }, true);
      addEventListener('hashchange', () => {
        const route = location.hash.slice(1).split('?')[0];
        if (route === '/' || (submitted?.operation === 'login' && route !== '/login')) submitted = null;
      });
      window.lunmiTakeSubmittedAccount = () => {
        const result = submitted;
        submitted = null;
        return result && Date.now() - result.time < 900000 ? result : null;
      };
    })();
    """

    private static let observeRegistrationResponse = """
    (() => {
      if (location.protocol !== 'file:' || !location.pathname.endsWith('/New_login_dist/index.html')) return;
      const originalFetch = window.fetch;
      const replies = [];
      const origin = '\(LunmiOpenService.faceOrigin)';
      const paths = ['/client/face-verification/open', '/client/face-verification/result'];
      window.fetch = async function (...args) {
        const response = await originalFetch.apply(this, args);
        try {
          const input = args[0];
          const request = new URL(input instanceof Request ? input.url : input, location.href);
          if (response.ok && response.url === request.href && request.origin === origin && paths.includes(request.pathname)) {
            const payload = await response.clone().json();
            if (payload.code === 0 && typeof payload.h5Url === 'string') {
              replies.push(payload);
              if (replies.length > 6) replies.shift();
            }
          }
        } catch {}
        return response;
      };
      window.lunmiReadRegistrationResult = target => {
        for (let i = replies.length - 1; i >= 0; i--) {
          if (new URL(replies[i].h5Url).href === new URL(target).href) {
            return replies.splice(i, 1)[0];
          }
        }
        return null;
      };
    })();
    """

    #if DEBUG
    private static let registrationOpenLogging = """
    (() => {
      if (location.protocol !== 'file:' || !location.pathname.endsWith('/New_login_dist/index.html')) return;
      const originalFetch = window.fetch;
      const origin = '\(LunmiOpenService.faceOrigin)';
      const path = '/client/face-verification/open';

      function log(fields) {
        try { window.webkit.messageHandlers.lunmiDebugOpen.postMessage(fields); } catch {}
      }

      window.fetch = async function (...args) {
        let request;
        try {
          const input = args[0];
          request = new URL(input instanceof Request ? input.url : input, location.href);
        } catch {}
        if (request?.origin !== origin || request.pathname !== path) return originalFetch.apply(this, args);

        log({ phase: 'request' });
        let response;
        try {
          response = await originalFetch.apply(this, args);
        } catch (error) {
          log({ phase: 'transportFailure' });
          throw error;
        }

        // 只读取响应副本，且只把允许的字段类型交给原生日志桥。
        const fields = { phase: 'response', httpStatus: response.status };
        if (response.url !== request.href) {
          log(fields);
          return response;
        }
        try {
          response.clone().json().then(payload => {
            const isObject = !!payload && typeof payload === 'object' && !Array.isArray(payload);
            if (!isObject) {
              log({ ...fields, isObject });
              return;
            }
            log({
              ...fields, isObject,
              code: Number.isSafeInteger(payload.code) ? payload.code : null,
              isNewUser: typeof payload.isNewUser === 'boolean' ? payload.isNewUser : null,
              hasH5Url: typeof payload.h5Url === 'string' && payload.h5Url.trim() !== '',
              hasLongToken: payload.longtoken != null,
              hasRoomId: (payload.roomId ?? payload.longtoken?.roomId) != null,
              hasWebSocketUrl: (payload.webSocketUrl ?? payload.longtoken?.webSocketUrl) != null
            });
          }, () => log({ ...fields, isObject: false }));
        } catch {
          log(fields);
        }
        return response;
      };
    })();
    """
    #endif
}
