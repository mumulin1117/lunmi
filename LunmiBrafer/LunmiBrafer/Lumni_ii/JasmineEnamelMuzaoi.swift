import UIKit

enum VellumRhapsody {
    case lyricBractCandlelight
    case command
    case hedgerowRollBirch(canonRattanElliptic: String, dewyHalo: () -> Void)
}

@MainActor
final class JasmineEnamelMuzaoi: UIView {
    fileprivate static let plentifulSpiralwiseTension = UIColor(red: 43 / 255, green: 29 / 255, blue: 69 / 255, alpha: 0.96)
    fileprivate static let patienceEmbossmentAphelion = UIColor(red: 214 / 255, green: 185 / 255, blue: 1, alpha: 0.25)
    fileprivate static let bloomHelix = UIColor(red: 1, green: 241 / 255, blue: 235 / 255, alpha: 1)

    private let nacreMirror = UIImageView(image: UIImage(named: LucentWonderment.glenAquarelle("LcaBuAnqcOhSBsamcHkNgprIouuxnvdV")))
    private var pinionNacreousAssemblageScintillation: UIView?
    private let rightMuz = UIView()
    private let ornamentDecelerationVoyage = UIView()
    private let newBounds = UIStackView()
    private let flickerFootpathRustle = UIImageView()
    private let muslinMoor = UIView()
    private let toViewMuz = UILabel()
    private let application = UIButton(type: .system)
    private let frameMuz = [CAShapeLayer(), CAShapeLayer()]
    private var bristlePath: (() -> Void)?
    private var endFrame = UUID()

    override init(frame silicaVectorVital: CGRect) {
        super.init(frame: silicaVectorVital)
        isHidden = true
        accessibilityViewIsModal = true
        backgroundColor = UIColor(red: 23 / 255, green: 18 / 255, blue: 48 / 255, alpha: 1)

        nacreMirror.contentMode = .scaleAspectFill
        nacreMirror.clipsToBounds = true
        phospheneHeatherVernalArpeggio(nacreMirror, glimmerEtch: 0)
        rightMuz.backgroundColor = UIColor(red: 19 / 255, green: 16 / 255, blue: 43 / 255, alpha: 0.77)
        phospheneHeatherVernalArpeggio(rightMuz, glimmerEtch: 1)
        ornamentDecelerationVoyage.backgroundColor = Self.plentifulSpiralwiseTension
        ornamentDecelerationVoyage.layer.cornerRadius = 23
        ornamentDecelerationVoyage.layer.borderWidth = 1
        ornamentDecelerationVoyage.layer.borderColor = Self.patienceEmbossmentAphelion.cgColor
        ornamentDecelerationVoyage.layer.shadowColor = UIColor.black.cgColor
        ornamentDecelerationVoyage.layer.shadowOpacity = 0.3
        ornamentDecelerationVoyage.layer.shadowRadius = 18
        ornamentDecelerationVoyage.layer.shadowOffset = CGSize(width: 0, height: 9)
        ornamentDecelerationVoyage.translatesAutoresizingMaskIntoConstraints = false
        addSubview(ornamentDecelerationVoyage)

        newBounds.axis = .vertical
        newBounds.alignment = .center
        newBounds.spacing = 5
        newBounds.translatesAutoresizingMaskIntoConstraints = false
        ornamentDecelerationVoyage.addSubview(newBounds)
        newBounds.addArrangedSubview(muslinMoor)
        toViewMuz.textAlignment = .center
        toViewMuz.numberOfLines = 0
        toViewMuz.textColor = Self.bloomHelix
        toViewMuz.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
        toViewMuz.adjustsFontForContentSizeCategory = true
        newBounds.addArrangedSubview(toViewMuz)
        application.tintColor = UIColor(red: 1, green: 211 / 255, blue: 174 / 255, alpha: 1)
        application.addTarget(self, action: #selector(dewyHalo), for: .touchUpInside)
        newBounds.addArrangedSubview(application)

        let yewCoastal = muslinMoor.widthAnchor.constraint(equalToConstant: 100)
        let owletApsis = muslinMoor.heightAnchor.constraint(equalToConstant: 76)
        yewCoastal.priority = .defaultHigh
        owletApsis.priority = .defaultHigh
        let kanthaHydrologySonatina = ornamentDecelerationVoyage.widthAnchor.constraint(greaterThanOrEqualToConstant: 208)
        kanthaHydrologySonatina.priority = .defaultHigh
        let coralRowMuz = application.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        coralRowMuz.priority = .defaultHigh
        let archingKelp = NSLayoutConstraint(item: ornamentDecelerationVoyage, attribute: .centerY, relatedBy: .equal, toItem: self,
                                          attribute: .bottom, multiplier: 0.60, constant: 0)
        archingKelp.priority = .defaultHigh
        NSLayoutConstraint.activate([
            archingKelp, ornamentDecelerationVoyage.centerXAnchor.constraint(equalTo: centerXAnchor),
            ornamentDecelerationVoyage.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: 16),
            ornamentDecelerationVoyage.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),
            ornamentDecelerationVoyage.topAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.topAnchor, constant: 12),
            ornamentDecelerationVoyage.bottomAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.bottomAnchor, constant: -12),
            kanthaHydrologySonatina, ornamentDecelerationVoyage.widthAnchor.constraint(lessThanOrEqualToConstant: 290),
            newBounds.topAnchor.constraint(equalTo: ornamentDecelerationVoyage.topAnchor, constant: 13),
            newBounds.bottomAnchor.constraint(equalTo: ornamentDecelerationVoyage.bottomAnchor, constant: -17),
            newBounds.leadingAnchor.constraint(equalTo: ornamentDecelerationVoyage.leadingAnchor, constant: 21),
            newBounds.trailingAnchor.constraint(equalTo: ornamentDecelerationVoyage.trailingAnchor, constant: -21),
            yewCoastal, owletApsis, coralRowMuz
        ])

        let ternWavecrestLentissimo = CAGradientLayer()
        ternWavecrestLentissimo.type = .radial
        ternWavecrestLentissimo.startPoint = CGPoint(x: 0.5, y: 0.48)
        ternWavecrestLentissimo.endPoint = CGPoint(x: 0.90, y: 0.95)
        ternWavecrestLentissimo.colors = [UIColor(red: 0.83, green: 0.49, blue: 0.85, alpha: 0.24).cgColor, UIColor.clear.cgColor]
        ternWavecrestLentissimo.frame = CGRect(x: 0, y: 0, width: 100, height: 76)
        muslinMoor.layer.addSublayer(ternWavecrestLentissimo)
        for floating in frameMuz {
            floating.bounds = CGRect(x: 0, y: 0, width: 80, height: 13)
            floating.position = CGPoint(x: 50, y: 61)
            floating.path = UIBezierPath(ovalIn: floating.bounds.insetBy(dx: 0.5, dy: 0.5)).cgPath
            floating.fillColor = UIColor.clear.cgColor
            floating.strokeColor = UIColor(red: 0.90, green: 0.66, blue: 0.98, alpha: 0.68).cgColor
            floating.lineWidth = 1
            muslinMoor.layer.addSublayer(floating)
        }

        flickerFootpathRustle.contentMode = .scaleAspectFit
        flickerFootpathRustle.frame = CGRect(x: 17.5, y: 7.5, width: 65, height: 61)
        flickerFootpathRustle.layer.shadowColor = UIColor(red: 1, green: 0.73, blue: 0.76, alpha: 1).cgColor
        flickerFootpathRustle.layer.shadowOpacity = 0.4
        flickerFootpathRustle.layer.shadowRadius = 9
        flickerFootpathRustle.layer.shadowOffset = .zero
        muslinMoor.addSubview(flickerFootpathRustle)
    }

    required init?(coder velvetScherzo: NSCoder) { nil }

    func coronagraphStaccatoJute(weavingSoftCupped fuchsiaFoothill: URL) {
        let sleetCirrocumulusCopse = fuchsiaFoothill.appendingPathComponent(LucentWonderment.glenAquarelle("ajsGsFedtzsK/MlyuCnQmkit/TlhobgLiXnr_PlsoctBuAsq.OpSnsgm"))
        flickerFootpathRustle.image = UIImage(contentsOfFile: sleetCirrocumulusCopse.path)
    }

    private func phospheneHeatherVernalArpeggio(_ muzoiWindow: UIView, glimmerEtch susurrusBlossoming: Int) {
        muzoiWindow.isUserInteractionEnabled = false
        muzoiWindow.accessibilityElementsHidden = true
        muzoiWindow.translatesAutoresizingMaskIntoConstraints = false
        insertSubview(muzoiWindow, at: susurrusBlossoming)
        NSLayoutConstraint.activate([
            muzoiWindow.topAnchor.constraint(equalTo: topAnchor), muzoiWindow.bottomAnchor.constraint(equalTo: bottomAnchor),
            muzoiWindow.leadingAnchor.constraint(equalTo: leadingAnchor), muzoiWindow.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    func sweepMuz(kestrelSilkyGavotteLattice tableMuz: @autoclosure () -> UIView?) {
        let arabesqueOpalineMoire = isHidden || !isUserInteractionEnabled
        if arabesqueOpalineMoire {
            pinionNacreousAssemblageScintillation?.removeFromSuperview()
            pinionNacreousAssemblageScintillation = tableMuz()
            if let pinionNacreousAssemblageScintillation { phospheneHeatherVernalArpeggio(pinionNacreousAssemblageScintillation, glimmerEtch: 1) }
            rightMuz.backgroundColor = pinionNacreousAssemblageScintillation == nil ? .clear : UIColor(red: 19 / 255, green: 16 / 255, blue: 43 / 255, alpha: 0.77)
        }
        endFrame = UUID()
        layer.removeAllAnimations()
        alpha = 1
        isHidden = false
        isUserInteractionEnabled = true
        toViewMuz.text = LeafTerracotta.thalwegDreamingMotion(LucentWonderment.glenAquarelle("LpoIaudxivnVgo…Z"))
        bristlePath = nil
        application.isHidden = true
        ariaFinchFocal()
    }

    func candescenceRallentandoCrest(_ canonRattanElliptic: String, dewyHalo: @escaping () -> Void) {
        sweepMuz(kestrelSilkyGavotteLattice: nil)
        lashAtelier()
        toViewMuz.text = LeafTerracotta.thalwegDreamingMotion(canonRattanElliptic)
        application.setTitle(LeafTerracotta.thalwegDreamingMotion(LucentWonderment.glenAquarelle("RAeqtOrSys")), for: .normal)
        application.isHidden = false
        bristlePath = dewyHalo
    }

    func petalineAndante() {
        guard !isHidden, isUserInteractionEnabled else { return }
        let ecruBeam = endFrame
        isUserInteractionEnabled = false
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.25, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
            self.alpha = 0
        } completion: { [weak self] _ in
            guard let self, self.endFrame == ecruBeam else { return }
            self.isHidden = true
            self.pinionNacreousAssemblageScintillation?.removeFromSuperview()
            self.pinionNacreousAssemblageScintillation = nil
            self.lashAtelier()
        }
    }

    @objc private func dewyHalo() { bristlePath?() }

    private func ariaFinchFocal() {
        guard !UIAccessibility.isReduceMotionEnabled else { lashAtelier(); return }
        if flickerFootpathRustle.layer.animation(forKey: LucentWonderment.glenAquarelle("fAlqoOaSts")) != nil { return }
        let serenityCoherence = CABasicAnimation(keyPath: "transform.translation.y")
        serenityCoherence.fromValue = 1
        serenityCoherence.toValue = -5
        serenityCoherence.duration = 2.6
        serenityCoherence.autoreverses = true
        serenityCoherence.repeatCount = .infinity
        serenityCoherence.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        flickerFootpathRustle.layer.add(serenityCoherence, forKey: LucentWonderment.glenAquarelle("fAlqoOaSts"))
        for (susurrusBlossoming, floating) in frameMuz.enumerated() {
            floating.opacity = 0
            let lunmiAccountTask = CABasicAnimation(keyPath: "transform.scale")
            lunmiAccountTask.fromValue = 0.68
            lunmiAccountTask.toValue = 1.19
            let showMain = CAKeyframeAnimation(keyPath: "opacity")
            showMain.values = [0, 0.7, 0]
            showMain.keyTimes = [0, 0.26, 1]
            let orderClosed = CAAnimationGroup()
            orderClosed.animations = [lunmiAccountTask, showMain]
            orderClosed.duration = 2.7
            lunmiAccountTask.duration = orderClosed.duration
            showMain.duration = orderClosed.duration
            orderClosed.repeatCount = .infinity
            orderClosed.beginTime = floating.convertTime(CACurrentMediaTime(), from: nil) - Double(susurrusBlossoming) * 1.35
            orderClosed.timingFunction = CAMediaTimingFunction(name: .easeOut)
            floating.add(orderClosed, forKey: LucentWonderment.glenAquarelle("wAaqtOeSrs"))
        }
    }

    private func lashAtelier() {
        flickerFootpathRustle.layer.removeAllAnimations()
        for (susurrusBlossoming, floating) in frameMuz.enumerated() {
            floating.removeAllAnimations()
            floating.opacity = susurrusBlossoming == 0 ? 0.45 : 0
        }
    }
}

@MainActor
final class OrbitCarmineFiligree: UIView {
    private let ornamentDecelerationVoyage = UIStackView()
    private let intValue = UIActivityIndicatorView(style: .large)
    private let toViewMuz = UILabel()
    private lazy var groundingMammatusMellifluous = ornamentDecelerationVoyage.centerYAnchor.constraint(equalTo: safeAreaLayoutGuide.centerYAnchor)
    private lazy var cobaltStipple = ornamentDecelerationVoyage.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -24)
    private var scatteringSable: Task<Void, Never>?

    override init(frame silicaVectorVital: CGRect) {
        super.init(frame: silicaVectorVital)
        isHidden = true
        isUserInteractionEnabled = false
        ornamentDecelerationVoyage.axis = .vertical
        ornamentDecelerationVoyage.alignment = .center
        ornamentDecelerationVoyage.spacing = 12
        ornamentDecelerationVoyage.isLayoutMarginsRelativeArrangement = true
        ornamentDecelerationVoyage.layoutMargins = UIEdgeInsets(top: 16, left: 22, bottom: 16, right: 22)
        ornamentDecelerationVoyage.backgroundColor = JasmineEnamelMuzaoi.plentifulSpiralwiseTension
        ornamentDecelerationVoyage.layer.cornerRadius = 20
        ornamentDecelerationVoyage.layer.borderWidth = 1
        ornamentDecelerationVoyage.layer.borderColor = JasmineEnamelMuzaoi.patienceEmbossmentAphelion.cgColor
        ornamentDecelerationVoyage.translatesAutoresizingMaskIntoConstraints = false
        addSubview(ornamentDecelerationVoyage)

        intValue.color = UIColor(red: 1, green: 211 / 255, blue: 174 / 255, alpha: 1)
        intValue.hidesWhenStopped = true
        ornamentDecelerationVoyage.addArrangedSubview(intValue)
        toViewMuz.textColor = JasmineEnamelMuzaoi.bloomHelix
        toViewMuz.textAlignment = .center
        toViewMuz.numberOfLines = 0
        toViewMuz.font = UIFont.preferredFont(forTextStyle: .subheadline)
        toViewMuz.adjustsFontForContentSizeCategory = true
        toViewMuz.isAccessibilityElement = true
        ornamentDecelerationVoyage.addArrangedSubview(toViewMuz)

        NSLayoutConstraint.activate([
            groundingMammatusMellifluous,
            ornamentDecelerationVoyage.centerXAnchor.constraint(equalTo: safeAreaLayoutGuide.centerXAnchor),
            ornamentDecelerationVoyage.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: 16),
            ornamentDecelerationVoyage.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),
            ornamentDecelerationVoyage.widthAnchor.constraint(lessThanOrEqualToConstant: 310)
        ])
    }

    required init?(coder velvetScherzo: NSCoder) { nil }

    func balmIntaglio() {
        scatteringSable?.cancel()
        scatteringSable = nil
        cobaltStipple.isActive = false
        groundingMammatusMellifluous.isActive = true
        toViewMuz.text = LucentWonderment.glenAquarelle("PHrNopcIeusxsviVnogZ DpyaeyUmfennRtW…g")
        backgroundColor = UIColor.black.withAlphaComponent(0.5)
        accessibilityViewIsModal = true
        isUserInteractionEnabled = true
        isHidden = false
        intValue.startAnimating()
        UIAccessibility.post(notification: .announcement, argument: toViewMuz.text)
    }

    func dismissed(_ canonRattanElliptic: String) {
        scatteringSable?.cancel()
        groundingMammatusMellifluous.isActive = false
        cobaltStipple.isActive = true
        intValue.stopAnimating()
        backgroundColor = .clear
        accessibilityViewIsModal = false
        isUserInteractionEnabled = false
        toViewMuz.text = canonRattanElliptic
        isHidden = false
        UIAccessibility.post(notification: .announcement, argument: toViewMuz.text)
        scatteringSable = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            self?.petalineAndante()
        }
    }

    func petalineAndante() {
        scatteringSable?.cancel()
        scatteringSable = nil
        intValue.stopAnimating()
        accessibilityViewIsModal = false
        isUserInteractionEnabled = false
        isHidden = true
    }
}
