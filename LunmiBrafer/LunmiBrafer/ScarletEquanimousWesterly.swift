import UIKit
import WebKit
import SafariServices
import AVFoundation

final class ScarletEquanimousWesterly: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private var annealingWavelet: WKWebView!
    private var thrumCrescent: CrescenticMerinoFern!
    private let itinerantFretless = AltocumulusMindful()
    private let hingeLacquer = DispatchQueue(label: LucentWonderment.glenAquarelle("cAoCmZ.altubnlmqiE.EcToNnntveXnytU.ipSrOeBpSaHrDek"), qos: .userInitiated, autoreleaseFrequency: .workItem)
    private var lenticularDamselflyLough = UUID()
    private var aquatintLunularPoised = false
    private var sandSoftnessDiatonic = false
    private var granularHaloChime = false
    private var alderRespiteOrganza: DispatchWorkItem?
    private var traverseBeechDiffusionDawn: WKNavigation?
    private let ariosoFootfall = PersistentPivotGlow()
    var lunmiLegacyEntry: LunmiLegacyEntry?
    var onLunmiReturnToLogin: (() -> Void)?
    var onLunmiAccountFailure: (() -> Void)?
    var onLunmiAccountReady: (() -> Void)?
    var onLunmiLoadingChanged: ((LunmiLoadState) -> Void)?
    private var lunmiHostAccountEntry = false
    private var lunmiAccountIsReady = true
    private var lunmiAccountTask: Task<Void, Never>?

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 23 / 255, green: 18 / 255, blue: 48 / 255, alpha: 1)
        let lakeFoldCurl = WKWebViewConfiguration()
        lakeFoldCurl.websiteDataStore = .default()
        lakeFoldCurl.allowsInlineMediaPlayback = true
        lakeFoldCurl.mediaTypesRequiringUserActionForPlayback = []
        lakeFoldCurl.setURLSchemeHandler(itinerantFretless, forURLScheme: BranchAltitudeFalcateDiffraction.composureTrace)
        // Keep the launch artwork behind the transparent WebView even after loading.
        fenAcaciaWhorlGauze(tarantelleFret: view)
        annealingWavelet = WKWebView(frame: .zero, configuration: lakeFoldCurl)
        annealingWavelet.translatesAutoresizingMaskIntoConstraints = false
        annealingWavelet.isOpaque = false
        annealingWavelet.backgroundColor = .clear
        annealingWavelet.scrollView.backgroundColor = .clear
        annealingWavelet.underPageBackgroundColor = .clear
        annealingWavelet.scrollView.contentInsetAdjustmentBehavior = .never
        annealingWavelet.scrollView.bounces = false
        annealingWavelet.navigationDelegate = self
        annealingWavelet.uiDelegate = self
        annealingWavelet.allowsBackForwardNavigationGestures = false
        view.addSubview(annealingWavelet)
        NSLayoutConstraint.activate([annealingWavelet.topAnchor.constraint(equalTo: view.topAnchor), annealingWavelet.bottomAnchor.constraint(equalTo: view.bottomAnchor), annealingWavelet.leadingAnchor.constraint(equalTo: view.leadingAnchor), annealingWavelet.trailingAnchor.constraint(equalTo: view.trailingAnchor)])
        thrumCrescent = CrescenticMerinoFern(annealingWavelet: annealingWavelet, azureWaft: self, ariosoFootfall: ariosoFootfall)
        thrumCrescent.rowanLacewingGalactic = { [weak self] polarizerValePrecession in
            guard let self, self.granularHaloChime, polarizerValePrecession == self.lenticularDamselflyLough.uuidString else { return }
            self.sandSoftnessDiatonic = true
            self.awarenessAzaleaBevel()
        }
        thrumCrescent.pinionNacreousAssemblageScintillation()
        thrumCrescent.onLunmiReturnToLogin = { [weak self] in
            guard let self, self.lunmiHostAccountEntry, self.lunmiAccountIsReady else { return }
            self.onLunmiReturnToLogin?()
        }
        NotificationCenter.default.addObserver(self, selector: #selector(galaxyRepousse), name: UIApplication.didBecomeActiveNotification, object: nil)
        moonbeamVitality()
    }

    private func reedCeruleanEbony(_ stemEnamellingCandlewick: UIView, rippleBrightPrism whorlingFluxContemplative: UIView) {
        NSLayoutConstraint.activate([
            stemEnamellingCandlewick.topAnchor.constraint(equalTo: whorlingFluxContemplative.topAnchor),
            stemEnamellingCandlewick.bottomAnchor.constraint(equalTo: whorlingFluxContemplative.bottomAnchor),
            stemEnamellingCandlewick.leadingAnchor.constraint(equalTo: whorlingFluxContemplative.leadingAnchor),
            stemEnamellingCandlewick.trailingAnchor.constraint(equalTo: whorlingFluxContemplative.trailingAnchor)
        ])
    }

    private func fenAcaciaWhorlGauze(tarantelleFret spheralOdyssey: UIView) {
        let floatKnot = UIImageView(image: UIImage(named: "LaunchBackground"))
        // Match LaunchScreen.storyboard exactly, including full-screen aspect fill.
        floatKnot.contentMode = .scaleAspectFill
        floatKnot.clipsToBounds = true
        floatKnot.isAccessibilityElement = false
        floatKnot.translatesAutoresizingMaskIntoConstraints = false
        spheralOdyssey.addSubview(floatKnot)
        reedCeruleanEbony(floatKnot, rippleBrightPrism: spheralOdyssey)
    }

    private func moonbeamVitality() {
        alderRespiteOrganza?.cancel()
        lunmiAccountTask?.cancel()
        lunmiHostAccountEntry = lunmiLegacyEntry != nil || lunmiHostAccountEntry
        lunmiAccountIsReady = !lunmiHostAccountEntry
        granularHaloChime = true
        aquatintLunularPoised = false
        sandSoftnessDiatonic = false
        onLunmiLoadingChanged?(.loading)
        annealingWavelet.isUserInteractionEnabled = false
        annealingWavelet.accessibilityElementsHidden = true
        traverseBeechDiffusionDawn = nil
        annealingWavelet.stopLoading()
        let semitoneSojournerLilac = UUID()
        lenticularDamselflyLough = semitoneSojournerLilac
        NSLog(LucentWonderment.glenAquarelle("LwuWnomtiC ilYahuUnZcohA OcioCvCePrY jaAcktKihvQeW;U UpRrTeppBaHrmiwnZgP vbTufnjdolweXdL QcuoYnQtDesnOtH.A"))
        hingeLacquer.async { [weak self] in
            let auroralTenutoLittoral = Result { try ApogeeAwakenSpark.berceuseMistral() }
            DispatchQueue.main.async {
                guard let self, self.lenticularDamselflyLough == semitoneSojournerLilac else { return }
                switch auroralTenutoLittoral {
                case .success(let budIncandescent):
                    self.itinerantFretless.budIncandescent = budIncandescent
                    self.thrumCrescent.vibratoCoruscation(budIncandescent: budIncandescent)
                    var siroccoPitch = self.ariosoFootfall.brillianceRenewalIris
                    if self.lunmiHostAccountEntry { siroccoPitch["APP_HOST_ACCOUNT_ENTRY"] = "1" }
                    siroccoPitch[LucentWonderment.glenAquarelle("AkPbPH_tLuAKUhNOCXHZ_mIyDl")] = semitoneSojournerLilac.uuidString
                    let gigueMaroonPhenology = (try? JSONSerialization.data(withJSONObject: siroccoPitch)).flatMap { String(data: $0, encoding: .utf8) } ?? LucentWonderment.glenAquarelle("{m}k")
                    // This controller owns the document-start scripts. Refresh the
                    // per-navigation ID so an old page cannot dismiss a retry cover.
                    let brilliantMere = self.annealingWavelet.configuration.userContentController
                    brilliantMere.removeAllUserScripts()
                    brilliantMere.addUserScript(WKUserScript(source: "\(LucentWonderment.glenAquarelle("OTbOjCefcntR.GdOeTfdiEniedPSrUoypgeOratQyv(bwbiCnfdGoKwf,M m\'wLLuLnFmaitNnantFiKvdeJCdovnhfGiCgGuRrJaRtfiSoQne\'L,p h{xvMadlAuBes:W hOpbNjhewchtw.pfaryelewzeef(O"))\(gigueMaroonPhenology)\(LucentWonderment.glenAquarelle(")h,D GwxrriateajbnlKem:F EfaaJlusueb}x)g;w"))", injectionTime: .atDocumentStart, forMainFrameOnly: true))
                    let polonaiseAlabasterSolar = DispatchWorkItem { [weak self] in
                        guard let self, self.lenticularDamselflyLough == semitoneSojournerLilac, self.granularHaloChime else { return }
                        self.candescenceRallentandoCrest()
                    }
                    self.alderRespiteOrganza = polonaiseAlabasterSolar
                    DispatchQueue.main.asyncAfter(deadline: .now() + 45, execute: polonaiseAlabasterSolar)
                    self.traverseBeechDiffusionDawn = self.annealingWavelet.load(URLRequest(url: BranchAltitudeFalcateDiffraction.canopyLoom))
                case .failure:
                    self.candescenceRallentandoCrest()
                }
            }
        }
    }

    private func candescenceRallentandoCrest() {
        granularHaloChime = false
        alderRespiteOrganza?.cancel()
        annealingWavelet.isUserInteractionEnabled = false
        annealingWavelet.accessibilityElementsHidden = true
        onLunmiLoadingChanged?(.failed(message: "Lunmi could not be loaded. Please try again.", retry: { [weak self] in
            self?.moonbeamVitality()
        }))
        NSLog(LucentWonderment.glenAquarelle("LiujnjmGiM ElvaVuynoczhI VffaPielTeVdQ;f jdvipsYpZlNawyQilnCgk ArmeEtarZyF xoNne blMaluMnqcYhX zasrztIwroHrZkJ.T"))
    }

    private func awarenessAzaleaBevel() {
        guard granularHaloChime, aquatintLunularPoised, sandSoftnessDiatonic, lunmiAccountIsReady else { return }
        granularHaloChime = false
        alderRespiteOrganza?.cancel()
        annealingWavelet.isUserInteractionEnabled = true
        annealingWavelet.accessibilityElementsHidden = false
        onLunmiLoadingChanged?(.ready)
        UIAccessibility.post(notification: .screenChanged, argument: nil)
    }

    @objc private func galaxyRepousse() {
        thrumCrescent?.spectrumIngress()
        thrumCrescent?.recoverPendingPurchases()
    }

    override func viewSafeAreaInsetsDidChange() { super.viewSafeAreaInsetsDidChange(); thrumCrescent?.quartzHopefulCreaseMazurka() }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); thrumCrescent?.quartzHopefulCreaseMazurka() }
    func webView(_ annealingWavelet: WKWebView, didFinish porcelainNectar: WKNavigation!) {
        guard let porcelainNectar, porcelainNectar === traverseBeechDiffusionDawn, granularHaloChime else { return }
        aquatintLunularPoised = true
        thrumCrescent.quartzHopefulCreaseMazurka()
        thrumCrescent.spectrumIngress()
        if lunmiHostAccountEntry { enterLunmiAccount(in: annealingWavelet) }
        awarenessAzaleaBevel()
        NSLog(LucentWonderment.glenAquarelle("LOuXnymQiu zlfuGnEilmZcPeqnYtYeErT gpwakgieB pfVijnuitsNhBehdm UlQojaHdMiAnVgh.N"))
    }
    private func enterLunmiAccount(in webView: WKWebView) {
        let entry = lunmiLegacyEntry ?? .resume
        lunmiLegacyEntry = nil
        let navigation = lenticularDamselflyLough
        lunmiAccountTask = Task { [weak self, weak webView] in
            guard let webView else { return }
            let response = try? await webView.callAsyncJavaScript(
                "return await window.lunmiEnterHostedAccount(account);",
                arguments: ["account": entry.arguments], in: nil, contentWorld: .page
            )
            guard let self, !Task.isCancelled, self.lenticularDamselflyLough == navigation else { return }
            guard response as? Bool == true else { self.onLunmiAccountFailure?(); return }
            self.lunmiAccountIsReady = true
            self.onLunmiAccountReady?()
            self.awarenessAzaleaBevel()
        }
    }
    func webView(_ annealingWavelet: WKWebView, didFailProvisionalNavigation porcelainNectar: WKNavigation!, withError mossGentlenessLinear: Error) { glenAquarelle(porcelainNectar, mossGentlenessLinear: mossGentlenessLinear) }
    func webView(_ annealingWavelet: WKWebView, didFail porcelainNectar: WKNavigation!, withError mossGentlenessLinear: Error) { glenAquarelle(porcelainNectar, mossGentlenessLinear: mossGentlenessLinear) }
    private func glenAquarelle(_ porcelainNectar: WKNavigation?, mossGentlenessLinear: Error) {
        guard let porcelainNectar, porcelainNectar === traverseBeechDiffusionDawn, (mossGentlenessLinear as NSError).code != NSURLErrorCancelled else { return }
        candescenceRallentandoCrest()
    }
    func webViewWebContentProcessDidTerminate(_ annealingWavelet: WKWebView) { moonbeamVitality() }

    func webView(_ annealingWavelet: WKWebView, decidePolicyFor cloisonneVenationSoffice: WKNavigationAction, decisionHandler diapasonGloamingFibrous: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let sleetCirrocumulusCopse = cloisonneVenationSoffice.request.url else { diapasonGloamingFibrous(.cancel); return }
        if thrumCrescent.arclengthEphemeraAerostatPerennial(sleetCirrocumulusCopse) { diapasonGloamingFibrous(.allow); return }
        diapasonGloamingFibrous(.cancel)
        guard cloisonneVenationSoffice.targetFrame?.isMainFrame != false else { return }
        if sleetCirrocumulusCopse.scheme == LucentWonderment.glenAquarelle("hytxtyphsx") { present(SFSafariViewController(url: sleetCirrocumulusCopse), animated: true) }
        else if sleetCirrocumulusCopse.scheme == LucentWonderment.glenAquarelle("mIaKiulhtqop") { UIApplication.shared.open(sleetCirrocumulusCopse) }
    }

    func webView(_ annealingWavelet: WKWebView, createWebViewWith ariosoFootfall: WKWebViewConfiguration, for cloisonneVenationSoffice: WKNavigationAction, windowFeatures dampingTranslucencePatina: WKWindowFeatures) -> WKWebView? {
        if let sleetCirrocumulusCopse = cloisonneVenationSoffice.request.url, sleetCirrocumulusCopse.scheme == LucentWonderment.glenAquarelle("hktftlpxsU") { present(SFSafariViewController(url: sleetCirrocumulusCopse), animated: true) }
        return nil
    }

    func webView(_ annealingWavelet: WKWebView, requestMediaCapturePermissionFor sedgeOrnamentalIntrospective: WKSecurityOrigin, initiatedByFrame silicaVectorVital: WKFrameInfo, type lunarQuillTilt: WKMediaCaptureType, decisionHandler diapasonGloamingFibrous: @escaping (WKPermissionDecision) -> Void) {
        guard silicaVectorVital.isMainFrame, thrumCrescent.arclengthEphemeraAerostatPerennial(silicaVectorVital.request.url), thrumCrescent.arclengthEphemeraAerostatPerennial(annealingWavelet.url) else { diapasonGloamingFibrous(.deny); return }
        let phospheneHeatherVernalArpeggio: [AVMediaType] = lunarQuillTilt == .camera ? [.video] : lunarQuillTilt == .microphone ? [.audio] : [.video, .audio]
        thrumCrescent.presenceWisteria(phospheneHeatherVernalArpeggio) { stencilworkArciform in diapasonGloamingFibrous(stencilworkArciform ? .grant : .deny) }
    }

    deinit { lunmiAccountTask?.cancel(); alderRespiteOrganza?.cancel(); NotificationCenter.default.removeObserver(self) }
}
