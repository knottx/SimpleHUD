//
//  SimpleHUD.swift
//  SimpleHUD
//
//  Created by Visarut Tippun on 13/4/21.
//  Copyright © 2026 Visarut Tippun. All rights reserved.
//

#if canImport(UIKit)

import UIKit

public enum SimpleHUDType: Sendable {
    case activityIndicator
    case circleStroke
    case circleRotateChase
    case circleSpinFade
    case threeDots
    case fiveBars
    /// A progress ring with a percentage label. `value` is clamped to `0...1`; NaN is shown as 0%.
    case progress(value: CGFloat)
    case icon(_ image: UIImage?)
}

/// A HUD overlay that covers a container view and shows a loading animation, a progress ring, or an icon.
///
/// Each `show(at:)` replaces the visible HUD, and one `dismiss()` removes it. All members must be used from the
/// main actor.
@MainActor
public class SimpleHUD: UIView {
    /// The views currently on screen, or `nil` while the HUD is hidden.
    private(set) var presentation: Presentation?

    public convenience init() {
        self.init(frame: .zero)
        self.backgroundColor = UIColor.black.withAlphaComponent(0.2)
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        let center = CGPoint(x: self.bounds.midX, y: self.bounds.midY)
        for item in self.presentation?.items ?? [] {
            item.view.center = CGPoint(x: center.x + item.offset.x, y: center.y + item.offset.y)
        }
    }

    /// Shows the HUD over `view`, centered in its bounds, and keeps it pinned to `view` while it resizes.
    ///
    /// A visible HUD is replaced. Calling `.progress` again with the same container and appearance updates the
    /// visible ring and label instead.
    public func show(at view: UIView,
                     type: SimpleHUDType = .activityIndicator,
                     tintColor: UIColor = .gray,
                     withBezels: Bool = true,
                     bezelsSize: CGSize = .init(width: 80, height: 80),
                     bezelsBlurEffect: UIBlurEffect.Style = .prominent) {
        let appearance = Appearance(tintColor: tintColor,
                                    withBezels: withBezels,
                                    bezelsSize: bezelsSize,
                                    bezelsBlurEffect: bezelsBlurEffect)
        if case let .progress(value) = type,
           let progress = self.presentation?.progress,
           self.presentation?.appearance == appearance,
           self.superview === view {
            progress.setValue(value)
            view.bringSubviewToFront(self)
            return
        }
        self.dismiss()
        self.present(type, at: view, appearance: appearance)
    }

    /// Removes the HUD immediately.
    public func dismiss() {
        self.presentation?.items.forEach { $0.view.removeFromSuperview() }
        self.presentation = nil
        self.removeFromSuperview()
    }
}

// MARK: - Presentation

extension SimpleHUD {
    struct Appearance: Equatable {
        var tintColor: UIColor
        var withBezels: Bool
        var bezelsSize: CGSize
        var bezelsBlurEffect: UIBlurEffect.Style
    }

    /// A content view that keeps its own size and stays centered in the HUD, moved by `offset`.
    ///
    /// Content is placed by `center` in `layoutSubviews()`, like 1.x, rather than by constraints: Auto Layout
    /// would center the alignment rect of images and round to pixels, which moves icons and indicators slightly.
    struct Item {
        let view: UIView
        let offset: CGPoint
    }

    /// The content of one visible HUD, in back-to-front order. The HUD owns these views and removes them together.
    struct Presentation {
        let appearance: Appearance
        let items: [Item]
        /// Set for `.progress`, so later progress values update the visible ring and label.
        let progress: ProgressIndicator?
    }

    /// The ring and label of a `.progress` HUD. Both are updated from the same clamped value.
    @MainActor
    final class ProgressIndicator {
        let ringView: UIView
        let ringLayer: CAShapeLayer
        let label: UILabel
        private(set) var value: CGFloat = 0

        init(tintColor: UIColor) {
            let width = CGFloat(50)
            let height = CGFloat(50)

            let center = CGPoint(x: width / 2, y: height / 2)
            let radiusCircle = width / 2
            let radiusProgress = width / 2 - 3

            let pathCircle = UIBezierPath(arcCenter: center, radius: radiusCircle, startAngle: -0.5 * .pi, endAngle: 1.5 * .pi, clockwise: true)
            let pathProgress = UIBezierPath(arcCenter: center, radius: radiusProgress, startAngle: -0.5 * .pi, endAngle: 1.5 * .pi, clockwise: true)

            let layerCircle = CAShapeLayer()
            let layerProgress = CAShapeLayer()
            layerCircle.path = pathCircle.cgPath
            layerCircle.fillColor = UIColor.clear.cgColor
            layerCircle.lineWidth = 3
            layerCircle.strokeColor = tintColor.cgColor

            layerProgress.path = pathProgress.cgPath
            layerProgress.fillColor = UIColor.clear.cgColor
            layerProgress.lineWidth = 5
            layerProgress.strokeColor = tintColor.cgColor
            layerProgress.strokeEnd = 0

            self.ringView = UIView(frame: CGRect(origin: .zero, size: CGSize(width: width, height: height)))
            self.ringView.layer.addSublayer(layerCircle)
            self.ringView.layer.addSublayer(layerProgress)
            self.ringLayer = layerProgress

            self.label = UILabel(frame: CGRect(origin: .zero, size: CGSize(width: width, height: height)))
            self.label.textColor = tintColor
            self.label.textAlignment = .center
            self.label.font = .systemFont(ofSize: 12)
        }

        /// Clamps `newValue` to `0...1` (NaN becomes 0), then animates the ring and updates the label to it.
        func setValue(_ newValue: CGFloat) {
            let value = SimpleHUD.clampedProgress(newValue)
            let previous = self.value
            self.value = value
            self.label.text = SimpleHUD.percentText(for: value)

            // Keep the model value in sync, without an implicit animation, so the ring stays correct even if
            // the explicit animation below is removed.
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            self.ringLayer.strokeEnd = value
            CATransaction.commit()

            let animation = CABasicAnimation(keyPath: "strokeEnd")
            animation.duration = 0.2
            animation.fromValue = previous > value ? 0 : previous
            animation.toValue = value
            animation.fillMode = .both
            animation.isRemovedOnCompletion = false
            self.ringLayer.add(animation, forKey: "animation")
        }
    }

    /// Maps any input to a displayable progress: NaN becomes 0 and everything else is clamped to `0...1`.
    nonisolated static func clampedProgress(_ value: CGFloat) -> CGFloat {
        guard !value.isNaN else { return 0 }
        return min(max(value, 0), 1)
    }

    /// The label text for a value that is already clamped to `0...1`.
    nonisolated static func percentText(for value: CGFloat) -> String {
        "\(Int(value * 100))%"
    }

    private func present(_ type: SimpleHUDType, at container: UIView, appearance: Appearance) {
        var items: [Item] = []
        var progress: ProgressIndicator?

        func addCentered(_ view: UIView, offset: CGPoint = .zero) {
            self.addSubview(view)
            items.append(Item(view: view, offset: offset))
        }

        if appearance.withBezels {
            addCentered(self.bezelView(size: appearance.bezelsSize,
                                       bezelsBlurEffect: appearance.bezelsBlurEffect))
        }

        let tintColor = appearance.tintColor
        switch type {
        case .activityIndicator:
            addCentered(self.activityIndicatorView(tintColor: tintColor), offset: CGPoint(x: 1.5, y: 1.5))
        case .circleStroke:
            addCentered(self.circleStrokeView(tintColor: tintColor))
        case .circleRotateChase:
            addCentered(self.circleRotateChaseView(tintColor: tintColor))
        case .circleSpinFade:
            addCentered(self.circleSpinFadeView(tintColor: tintColor))
        case .threeDots:
            addCentered(self.threeDotsView(tintColor: tintColor))
        case .fiveBars:
            addCentered(self.fiveBarsView(tintColor: tintColor))
        case let .progress(value):
            let indicator = ProgressIndicator(tintColor: tintColor)
            indicator.setValue(value)
            addCentered(indicator.ringView)
            addCentered(indicator.label)
            progress = indicator
        case let .icon(image):
            addCentered(self.iconView(image: image, tintColor: tintColor))
        }

        self.presentation = Presentation(appearance: appearance, items: items, progress: progress)
        self.attach(to: container)
        self.setNeedsLayout()
    }

    /// Adds the HUD to `container` and pins it to the container's bounds, so it follows the container when it
    /// resizes. A `UIScrollView` is pinned through its `frameLayoutGuide`, which keeps the HUD over the visible
    /// area instead of attaching it to the scrollable content.
    private func attach(to container: UIView) {
        self.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(self)

        let constraints: [NSLayoutConstraint]
        if let scrollView = container as? UIScrollView {
            let guide = scrollView.frameLayoutGuide
            constraints = [self.topAnchor.constraint(equalTo: guide.topAnchor),
                           self.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
                           self.bottomAnchor.constraint(equalTo: guide.bottomAnchor),
                           self.trailingAnchor.constraint(equalTo: guide.trailingAnchor)]
        } else {
            constraints = [self.topAnchor.constraint(equalTo: container.topAnchor),
                           self.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                           self.bottomAnchor.constraint(equalTo: container.bottomAnchor),
                           self.trailingAnchor.constraint(equalTo: container.trailingAnchor)]
        }
        NSLayoutConstraint.activate(constraints)
    }
}

// MARK: - Content views

extension SimpleHUD {
    private func bezelView(size: CGSize, bezelsBlurEffect: UIBlurEffect.Style) -> UIVisualEffectView {
        let view: UIVisualEffectView = .init(frame: CGRect(origin: .zero, size: size))
        view.effect = UIBlurEffect(style: bezelsBlurEffect)
        view.layer.cornerRadius = 16
        view.layer.cornerCurve = .continuous
        view.layer.masksToBounds = true
        return view
    }

    private func activityIndicatorView(tintColor: UIColor) -> UIView {
        let animation = UIActivityIndicatorView(frame: CGRect(origin: .zero, size: CGSize(width: 50, height: 50)))
        animation.style = .large
        animation.color = tintColor
        animation.hidesWhenStopped = true
        animation.startAnimating()
        return animation
    }

    private func circleStrokeView(tintColor: UIColor) -> UIView {
        let width = CGFloat(40)
        let height = CGFloat(40)

        let beginTime = 0.5
        let durationStart = 1.2
        let durationStop = 0.7

        let animationRotation: CABasicAnimation = .init(keyPath: "transform.rotation")
        animationRotation.byValue = 2 * Float.pi
        animationRotation.timingFunction = CAMediaTimingFunction(name: .linear)

        let animationStart: CABasicAnimation = .init(keyPath: "strokeStart")
        animationStart.duration = durationStart
        animationStart.timingFunction = CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)
        animationStart.fromValue = 0
        animationStart.toValue = 1
        animationStart.beginTime = beginTime

        let animationStop: CABasicAnimation = .init(keyPath: "strokeEnd")
        animationStop.duration = durationStop
        animationStop.timingFunction = CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)
        animationStop.fromValue = 0
        animationStop.toValue = 1

        let animation: CAAnimationGroup = .init()
        animation.animations = [animationRotation, animationStop, animationStart]
        animation.duration = durationStart + beginTime
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        animation.fillMode = .forwards

        let path: UIBezierPath = .init(arcCenter: CGPoint(x: width / 2, y: height / 2), radius: width / 2,
                                       startAngle: -0.5 * .pi, endAngle: 1.5 * .pi, clockwise: true)

        let layer = CAShapeLayer()
        layer.frame = CGRect(x: 0, y: 0, width: width, height: height)
        layer.path = path.cgPath
        layer.fillColor = nil
        layer.strokeColor = tintColor.cgColor
        layer.lineWidth = 3
        layer.add(animation, forKey: "animation")

        let animationView = UIView(frame: CGRect(origin: .zero, size: CGSize(width: width, height: height)))
        animationView.layer.addSublayer(layer)
        return animationView
    }

    private func circleRotateChaseView(tintColor: UIColor) -> UIView {
        let width = CGFloat(40)
        let height = CGFloat(40)

        let spacing: CGFloat = 3
        let radius = (width - 4 * spacing) / 3.5
        let radiusX = (width - radius) / 2

        let duration: CFTimeInterval = 1.5

        let path = UIBezierPath(arcCenter: CGPoint(x: radius / 2, y: radius / 2),
                                radius: radius / 2, startAngle: 0, endAngle: 2 * .pi, clockwise: false)

        let pathPosition = UIBezierPath(arcCenter: CGPoint(x: width / 2, y: height / 2),
                                        radius: radiusX, startAngle: 1.5 * .pi, endAngle: 3.5 * .pi, clockwise: true)

        let animationView = UIView(frame: CGRect(origin: .zero, size: CGSize(width: width, height: height)))

        for i in 0..<5 {
            let rate = Float(i) * 1 / 5
            let fromScale = 1 - rate
            let toScale = 0.2 + rate
            let timeFunc = CAMediaTimingFunction(controlPoints: 0.5, 0.15 + rate, 0.25, 1)

            let animationScale = CABasicAnimation(keyPath: "transform.scale")
            animationScale.duration = duration
            animationScale.repeatCount = HUGE
            animationScale.fromValue = fromScale
            animationScale.toValue = toScale

            let animationPosition = CAKeyframeAnimation(keyPath: "position")
            animationPosition.duration = duration
            animationPosition.repeatCount = HUGE
            animationPosition.path = pathPosition.cgPath

            let animation = CAAnimationGroup()
            animation.animations = [animationScale, animationPosition]
            animation.timingFunction = timeFunc
            animation.duration = duration
            animation.repeatCount = .infinity
            animation.isRemovedOnCompletion = false

            let layer = CAShapeLayer()
            layer.frame = CGRect(x: 0, y: 0, width: radius, height: radius)
            layer.path = path.cgPath
            layer.fillColor = tintColor.cgColor
            layer.add(animation, forKey: "animation")
            animationView.layer.addSublayer(layer)
        }

        return animationView
    }

    private func circleSpinFadeView(tintColor: UIColor) -> UIView {
        let width = CGFloat(40)

        let spacing: CGFloat = 3
        let radius = (width - 4 * spacing) / 3.5
        let radiusX = (width - radius) / 2

        let duration = 1.0
        let beginTime = CACurrentMediaTime()
        let beginTimes: [CFTimeInterval] = [0.84, 0.72, 0.6, 0.48, 0.36, 0.24, 0.12, 0]

        let animationScale = CAKeyframeAnimation(keyPath: "transform.scale")
        animationScale.keyTimes = [0, 0.5, 1]
        animationScale.values = [1, 0.4, 1]
        animationScale.duration = duration

        let animationOpacity = CAKeyframeAnimation(keyPath: "opacity")
        animationOpacity.keyTimes = [0, 0.5, 1]
        animationOpacity.values = [1, 0.3, 1]
        animationOpacity.duration = duration

        let animation = CAAnimationGroup()
        animation.animations = [animationScale, animationOpacity]
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        animation.duration = duration
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false

        let path = UIBezierPath(arcCenter: CGPoint(x: radius / 2, y: radius / 2),
                                radius: radius / 2, startAngle: 0, endAngle: 2 * .pi, clockwise: false)

        let animationView = UIView(frame: CGRect(origin: .zero, size: CGSize(width: width, height: width)))

        for i in 0..<8 {
            let angle = .pi / 4 * CGFloat(i)

            let layer = CAShapeLayer()
            layer.path = path.cgPath
            layer.fillColor = tintColor.cgColor
            layer.backgroundColor = nil
            layer.frame = CGRect(x: radiusX * (cos(angle) + 1), y: radiusX * (sin(angle) + 1), width: radius, height: radius)

            animation.beginTime = beginTime - beginTimes[i]

            layer.add(animation, forKey: "animation")
            animationView.layer.addSublayer(layer)
        }

        return animationView
    }

    private func threeDotsView(tintColor: UIColor) -> UIView {
        let width = CGFloat(40)
        let height = CGFloat(40)

        let spacing: CGFloat = 3
        let radius: CGFloat = (width - spacing * 2) / 3
        let ypos: CGFloat = (height - radius) / 2

        let beginTime = CACurrentMediaTime()
        let beginTimes = [0.36, 0.24, 0.12]
        let timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.68, 0.18, 1.08)

        let animation = CAKeyframeAnimation(keyPath: "transform.scale")
        animation.keyTimes = [0, 0.5, 1]
        animation.timingFunctions = [timingFunction, timingFunction]
        animation.values = [1, 0.3, 1]
        animation.duration = 1
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false

        let path = UIBezierPath(arcCenter: CGPoint(x: radius / 2, y: radius / 2),
                                radius: radius / 2, startAngle: 0, endAngle: 2 * .pi, clockwise: false)

        let animationView = UIView(frame: CGRect(origin: .zero, size: CGSize(width: width, height: height)))

        for i in 0..<3 {
            let layer = CAShapeLayer()
            layer.frame = CGRect(x: (radius + spacing) * CGFloat(i), y: ypos, width: radius, height: radius)
            layer.path = path.cgPath
            layer.fillColor = tintColor.cgColor

            animation.beginTime = beginTime - beginTimes[i]

            layer.add(animation, forKey: "animation")
            animationView.layer.addSublayer(layer)
        }

        return animationView
    }

    private func fiveBarsView(tintColor: UIColor) -> UIView {
        let width = CGFloat(40)
        let height = CGFloat(24)

        let lineWidth = width / 9

        let beginTime = CACurrentMediaTime()
        let beginTimes = [0.5, 0.4, 0.3, 0.2, 0.1]
        let timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.68, 0.18, 1.08)

        let animation = CAKeyframeAnimation(keyPath: "transform.scale.y")
        animation.keyTimes = [0, 0.5, 1]
        animation.timingFunctions = [timingFunction, timingFunction]
        animation.values = [1, 0.4, 1]
        animation.duration = 1
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false

        let path = UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: lineWidth, height: height), cornerRadius: width / 2)

        let animationView = UIView(frame: CGRect(origin: .zero, size: CGSize(width: width, height: height)))

        for i in 0..<5 {
            let layer = CAShapeLayer()
            layer.frame = CGRect(x: lineWidth * 2 * CGFloat(i), y: 0, width: lineWidth, height: height)
            layer.path = path.cgPath
            layer.backgroundColor = nil
            layer.fillColor = tintColor.cgColor

            animation.beginTime = beginTime - beginTimes[i]

            layer.add(animation, forKey: "animation")
            animationView.layer.addSublayer(layer)
        }

        return animationView
    }

    private func iconView(image: UIImage?, tintColor: UIColor) -> UIView {
        let iconImageView = UIImageView(frame: CGRect(origin: .zero, size: CGSize(width: 40, height: 40)))
        iconImageView.image = image
        iconImageView.tintColor = tintColor
        iconImageView.contentMode = .scaleAspectFit
        return iconImageView
    }
}

#endif
