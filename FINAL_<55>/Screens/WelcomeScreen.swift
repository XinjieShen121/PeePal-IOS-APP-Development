import UIKit

/// The logo greets people while the map loads behind it. The paper rolls down, then opens onto the map.
///
/// Core Animation draws it, because loading the map keeps the main thread busy and would stall a SwiftUI
/// animation. This way the paper keeps rolling during that wait. A tap skips it.
/// Its first frame matches LaunchScreen.storyboard. Change them together.
final class WelcomeScreen: UIViewController {
    /// The logo is drawn on a 1000-point grid and shown 220 points wide
    private static let unit: CGFloat = 0.22
    private static let edge = 20 * unit
    private static let rowHeight: CGFloat = 88

    private let finish: () -> Void
    private let page = UIView()
    private let logo = UIImageView(image: UIImage(named: "Welcome"))
    private let name = UILabel()
    private let happyEyes = CAShapeLayer()
    private let slot = CALayer()
    private let strip = CALayer()
    private var hasPlayed = false

    init(finish: @escaping () -> Void) {
        self.finish = finish
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("Made in code only") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.accessibilityElementsHidden = true // Nothing to read or do here; the map is what matters
        view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(skip)))

        page.backgroundColor = UIColor(named: "WelcomePage")
        name.text = "PeePal"
        name.font = UIFont(name: "AvenirNext-Bold", size: 36)
        name.textColor = UIColor(named: "WelcomeInk")
        view.addSubview(page)
        page.addSubview(logo)
        page.addSubview(name)

        happyEyes.path = Self.discs // White, over the open eyes
        happyEyes.fillColor = UIColor.white.cgColor
        let lids = CAShapeLayer()
        lids.path = Self.lids
        lids.fillColor = nil
        lids.strokeColor = UIColor.black.cgColor
        lids.lineWidth = 22 * Self.unit
        lids.lineCap = .round
        happyEyes.addSublayer(lids)
        happyEyes.opacity = 0
        logo.layer.addSublayer(happyEyes)

        slot.masksToBounds = true
        strip.backgroundColor = UIColor.white.cgColor
        strip.borderColor = UIColor.black.cgColor
        strip.borderWidth = Self.edge
        slot.addSublayer(strip)
        view.layer.addSublayer(slot)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        page.frame = view.bounds
        logo.bounds.size = CGSize(width: 340, height: 340)
        logo.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY - 20)
        name.sizeToFit()
        name.frame.origin = CGPoint(x: view.bounds.midX - name.bounds.width / 2, y: logo.frame.maxY - 52)
        if !hasPlayed { layOutPaper() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !hasPlayed else { return }
        hasPlayed = true
        UIAccessibility.isReduceMotionEnabled ? fade() : pull()
    }

    @objc private func skip() { finish() }

    // MARK: Paper

    /// Where the paper hangs below the face, down to the bottom of the screen
    private var paperFrame: CGRect {
        let unit = Self.unit
        let left = logo.frame.minX + 60, top = logo.frame.minY + 60
        let start = CGPoint(x: left + 168 * unit, y: top + 650 * unit)
        return CGRect(x: start.x, y: start.y, width: 507 * unit, height: max(0, view.bounds.maxY - start.y))
    }

    /// The strip is as long as the screen and starts mostly rolled up, out of sight above the slot
    private func layOutPaper() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        slot.frame = paperFrame
        let length = slot.bounds.height + 24
        strip.frame = CGRect(x: 0, y: 170 * Self.unit - length, width: slot.bounds.width, height: length)
        strip.sublayers?.forEach { $0.removeFromSuperlayer() }

        let tears = CAShapeLayer(), rows = CGMutablePath()
        for y in stride(from: length - Self.rowHeight, to: 0, by: -Self.rowHeight) {
            rows.move(to: CGPoint(x: Self.edge * 2, y: y))
            rows.addLine(to: CGPoint(x: strip.bounds.width - Self.edge * 1.5, y: y))
        }
        tears.path = rows
        tears.strokeColor = UIColor.black.withAlphaComponent(0.35).cgColor
        tears.lineWidth = 2.5
        tears.lineCap = .round
        tears.lineDashPattern = [0.01, 7]
        strip.addSublayer(tears)
        CATransaction.commit()
    }

    private func pull() {
        let from = strip.position.y, to = from + slot.bounds.height - 170 * Self.unit + 12
        run(for: 0.8, then: { [weak self] in self?.open() }) {
            // Holds still for a moment, then rolls
            let roll = CAKeyframeAnimation(keyPath: "position.y")
            roll.values = [from, from, to]
            roll.keyTimes = [0, 0.35, 1]
            roll.timingFunctions = [CAMediaTimingFunction(name: .linear), CAMediaTimingFunction(name: .easeInEaseOut)]
            strip.position.y = to
            strip.add(roll, forKey: nil)

            let smile = CAKeyframeAnimation(keyPath: "opacity")
            smile.values = [0, 1]
            smile.keyTimes = [0, 0.35, 1]
            smile.calculationMode = .discrete
            happyEyes.opacity = 1
            happyEyes.add(smile, forKey: nil)
        }
    }

    /// The paper grows to the size of the screen and turns into the map
    private func open() {
        let start = slot.frame, end = view.bounds.insetBy(dx: -12, dy: -12)

        let hole = CAShapeLayer()
        hole.fillRule = .evenOdd
        page.layer.mask = hole

        let sheet = CAShapeLayer()
        sheet.strokeColor = UIColor.black.cgColor
        sheet.lineWidth = Self.edge
        view.layer.insertSublayer(sheet, below: slot)

        run(for: 0.4, then: finish) {
            animate(hole, "path", from: around(start), to: around(end))
            animate(sheet, "path", from: threeSides(of: start), to: threeSides(of: end))
            animate(sheet, "fillColor", from: UIColor.white.cgColor, to: UIColor.white.withAlphaComponent(0).cgColor)
            slot.isHidden = true
        }
    }

    private func fade() {
        run(for: 0.8, then: finish) {
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [1, 1, 0]
            fade.keyTimes = [0, 0.65, 1]
            view.layer.opacity = 0
            view.layer.add(fade, forKey: nil)
        }
    }

    // MARK: Helpers

    private func run(for duration: TimeInterval, then next: @escaping () -> Void, _ changes: () -> Void) {
        CATransaction.begin()
        CATransaction.setAnimationDuration(duration)
        CATransaction.setCompletionBlock(next)
        changes()
        CATransaction.commit()
    }

    private func animate(_ layer: CAShapeLayer, _ key: String, from: Any, to: Any) {
        let change = CABasicAnimation(keyPath: key)
        change.fromValue = from
        change.toValue = to
        change.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.setValue(to, forKey: key)
        layer.add(change, forKey: key)
    }

    /// Everything on screen except `gap`
    private func around(_ gap: CGRect) -> CGPath {
        let path = CGMutablePath()
        path.addRect(view.bounds.insetBy(dx: -40, dy: -40))
        path.addRect(gap)
        return path
    }

    /// Open at the top, where the paper meets the face
    private func threeSides(of rect: CGRect) -> CGPath {
        let line = rect.insetBy(dx: Self.edge / 2, dy: 0), path = CGMutablePath()
        path.addLines(between: [CGPoint(x: line.minX, y: line.minY), CGPoint(x: line.minX, y: line.maxY),
                                CGPoint(x: line.maxX, y: line.maxY), CGPoint(x: line.maxX, y: line.minY)])
        return path
    }

    private static let eyes = [294.0, 528.0].map { CGPoint(x: 60 + $0 * unit, y: 60 + 409 * unit) }

    private static let discs: CGPath = {
        let path = CGMutablePath(), size = 104 * unit
        for eye in eyes { path.addEllipse(in: CGRect(x: eye.x - size / 2, y: eye.y - size / 2, width: size, height: size)) }
        return path
    }()

    private static let lids: CGPath = {
        let path = CGMutablePath(), half = 42 * unit
        for eye in eyes {
            path.move(to: CGPoint(x: eye.x - half, y: eye.y + 16 * unit))
            path.addQuadCurve(to: CGPoint(x: eye.x + half, y: eye.y + 16 * unit), control: CGPoint(x: eye.x, y: eye.y - 48 * unit))
        }
        return path
    }()
}
