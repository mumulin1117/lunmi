import UIKit

enum LunmiLoadState {
    case loading
    case ready
    case failed(message: String, retry: () -> Void)
}

@MainActor
final class LunmiLoadingOverlay: UIView {
    private let wallpaper = UIImageView(image: UIImage(named: "LaunchBackground"))
    private var previousPage: UIView?
    private let scrim = UIView()
    private let panel = UIView()
    private let stack = UIStackView()
    private let lantern = UIImageView()
    private let art = UIView()
    private let title = UILabel()
    private let retryButton = UIButton(type: .system)
    private let ripples = [CAShapeLayer(), CAShapeLayer()]
    private var retryAction: (() -> Void)?
    private var revision = UUID()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isHidden = true
        accessibilityViewIsModal = true
        backgroundColor = UIColor(red: 23 / 255, green: 18 / 255, blue: 48 / 255, alpha: 1)

        wallpaper.contentMode = .scaleAspectFill
        wallpaper.clipsToBounds = true
        pinBackground(wallpaper, at: 0)
        scrim.backgroundColor = UIColor(red: 19 / 255, green: 16 / 255, blue: 43 / 255, alpha: 0.77)
        pinBackground(scrim, at: 1)
        panel.backgroundColor = UIColor(red: 43 / 255, green: 29 / 255, blue: 69 / 255, alpha: 0.96)
        panel.layer.cornerRadius = 23
        panel.layer.borderWidth = 1
        panel.layer.borderColor = UIColor(red: 214 / 255, green: 185 / 255, blue: 1, alpha: 0.25).cgColor
        panel.layer.shadowColor = UIColor.black.cgColor
        panel.layer.shadowOpacity = 0.3
        panel.layer.shadowRadius = 18
        panel.layer.shadowOffset = CGSize(width: 0, height: 9)
        panel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(panel)

        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 5
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(stack)
        stack.addArrangedSubview(art)
        title.textAlignment = .center
        title.numberOfLines = 0
        title.textColor = UIColor(red: 1, green: 241 / 255, blue: 235 / 255, alpha: 1)
        title.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
        title.adjustsFontForContentSizeCategory = true
        stack.addArrangedSubview(title)
        retryButton.tintColor = UIColor(red: 1, green: 211 / 255, blue: 174 / 255, alpha: 1)
        retryButton.addTarget(self, action: #selector(retry), for: .touchUpInside)
        stack.addArrangedSubview(retryButton)

        let artWidth = art.widthAnchor.constraint(equalToConstant: 100)
        let artHeight = art.heightAnchor.constraint(equalToConstant: 76)
        artWidth.priority = .defaultHigh
        artHeight.priority = .defaultHigh
        let minimumWidth = panel.widthAnchor.constraint(greaterThanOrEqualToConstant: 208)
        minimumWidth.priority = .defaultHigh
        let retryHeight = retryButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        retryHeight.priority = .defaultHigh
        // 启动画面已有标志，面板沿相同轴线稍下移，避免遮住标志。
        let position = NSLayoutConstraint(item: panel, attribute: .centerY, relatedBy: .equal, toItem: self,
                                          attribute: .bottom, multiplier: 0.60, constant: 0)
        position.priority = .defaultHigh
        NSLayoutConstraint.activate([
            position, panel.centerXAnchor.constraint(equalTo: centerXAnchor),
            panel.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: 16),
            panel.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),
            panel.topAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.topAnchor, constant: 12),
            panel.bottomAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.bottomAnchor, constant: -12),
            minimumWidth, panel.widthAnchor.constraint(lessThanOrEqualToConstant: 290),
            stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 13),
            stack.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -17),
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 21),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -21),
            artWidth, artHeight, retryHeight
        ])

        let moonlight = CAGradientLayer()
        moonlight.type = .radial
        moonlight.startPoint = CGPoint(x: 0.5, y: 0.48)
        moonlight.endPoint = CGPoint(x: 0.90, y: 0.95)
        moonlight.colors = [UIColor(red: 0.83, green: 0.49, blue: 0.85, alpha: 0.24).cgColor, UIColor.clear.cgColor]
        moonlight.frame = CGRect(x: 0, y: 0, width: 100, height: 76)
        art.layer.addSublayer(moonlight)
        for ripple in ripples {
            ripple.bounds = CGRect(x: 0, y: 0, width: 80, height: 13)
            ripple.position = CGPoint(x: 50, y: 61)
            ripple.path = UIBezierPath(ovalIn: ripple.bounds.insetBy(dx: 0.5, dy: 0.5)).cgPath
            ripple.fillColor = UIColor.clear.cgColor
            ripple.strokeColor = UIColor(red: 0.90, green: 0.66, blue: 0.98, alpha: 0.68).cgColor
            ripple.lineWidth = 1
            art.layer.addSublayer(ripple)
        }

        if let url = Bundle.main.url(forResource: "login_lotus", withExtension: "png", subdirectory: "New_login_dist/assets/lunmi") {
            lantern.image = UIImage(contentsOfFile: url.path)
        }
        lantern.contentMode = .scaleAspectFit
        lantern.frame = CGRect(x: 17.5, y: 7.5, width: 65, height: 61)
        lantern.layer.shadowColor = UIColor(red: 1, green: 0.73, blue: 0.76, alpha: 1).cgColor
        lantern.layer.shadowOpacity = 0.4
        lantern.layer.shadowRadius = 9
        lantern.layer.shadowOffset = .zero
        art.addSubview(lantern)
    }

    required init?(coder: NSCoder) { nil }

    private func pinBackground(_ view: UIView, at index: Int) {
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        view.translatesAutoresizingMaskIntoConstraints = false
        insertSubview(view, at: index)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: topAnchor), view.bottomAnchor.constraint(equalTo: bottomAnchor),
            view.leadingAnchor.constraint(equalTo: leadingAnchor), view.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    func show(over snapshot: @autoclosure () -> UIView?) {
        let startsNewPresentation = isHidden || !isUserInteractionEnabled
        if startsNewPresentation {
            previousPage?.removeFromSuperview()
            previousPage = snapshot()
            if let previousPage { pinBackground(previousPage, at: 1) }
            scrim.backgroundColor = previousPage == nil ? .clear : UIColor(red: 19 / 255, green: 16 / 255, blue: 43 / 255, alpha: 0.77)
        }
        revision = UUID()
        layer.removeAllAnimations()
        alpha = 1
        isHidden = false
        isUserInteractionEnabled = true
        title.text = LeafTerracotta.thalwegDreamingMotion("Loading…")
        retryAction = nil
        retryButton.isHidden = true
        animateLantern()
    }

    func showError(_ message: String, retry: @escaping () -> Void) {
        show(over: nil)
        stopLantern()
        title.text = LeafTerracotta.thalwegDreamingMotion(message)
        retryButton.setTitle(LeafTerracotta.thalwegDreamingMotion("Retry"), for: .normal)
        retryButton.isHidden = false
        retryAction = retry
    }

    func dismiss() {
        guard !isHidden, isUserInteractionEnabled else { return }
        let current = revision
        // 仅在目标页可交互后淡出，淡出不再拦截触摸。
        isUserInteractionEnabled = false
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.25, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
            self.alpha = 0
        } completion: { [weak self] _ in
            guard let self, self.revision == current else { return }
            self.isHidden = true
            self.previousPage?.removeFromSuperview()
            self.previousPage = nil
            self.stopLantern()
        }
    }

    @objc private func retry() { retryAction?() }

    private func animateLantern() {
        guard !UIAccessibility.isReduceMotionEnabled else { stopLantern(); return }
        if lantern.layer.animation(forKey: "float") != nil { return }
        let float = CABasicAnimation(keyPath: "transform.translation.y")
        float.fromValue = 1
        float.toValue = -5
        float.duration = 2.6
        float.autoreverses = true
        float.repeatCount = .infinity
        float.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        lantern.layer.add(float, forKey: "float")
        for (index, ripple) in ripples.enumerated() {
            ripple.opacity = 0
            let expansion = CABasicAnimation(keyPath: "transform.scale")
            expansion.fromValue = 0.68
            expansion.toValue = 1.19
            let shimmer = CAKeyframeAnimation(keyPath: "opacity")
            shimmer.values = [0, 0.7, 0]
            shimmer.keyTimes = [0, 0.26, 1]
            let water = CAAnimationGroup()
            water.animations = [expansion, shimmer]
            water.duration = 2.7
            // 子动画使用同一周期，第二道水波错开半拍。
            expansion.duration = water.duration
            shimmer.duration = water.duration
            water.repeatCount = .infinity
            water.beginTime = ripple.convertTime(CACurrentMediaTime(), from: nil) - Double(index) * 1.35
            water.timingFunction = CAMediaTimingFunction(name: .easeOut)
            ripple.add(water, forKey: "water")
        }
    }

    private func stopLantern() {
        lantern.layer.removeAllAnimations()
        for (index, ripple) in ripples.enumerated() {
            ripple.removeAllAnimations()
            ripple.opacity = index == 0 ? 0.45 : 0
        }
    }
}
