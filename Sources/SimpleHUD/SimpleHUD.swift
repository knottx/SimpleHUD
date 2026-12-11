//
//  SimpleHUD.swift
//  SimpleHUD
//
//  Created by Visarut Tippun on 12/12/2026.
//  Copyright © 2026 Visarut Tippun. All rights reserved.
//

#if canImport(UIKit)

import UIKit

public enum SimpleHUDType: Sendable {
    case activityIndicator
    case circleStroke
}

/// A HUD overlay that covers a container view and shows a loading animation.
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
    /// A visible HUD is replaced.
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
    struct Appearance {
        var tintColor: UIColor
        var withBezels: Bool
        var bezelsSize: CGSize
        var bezelsBlurEffect: UIBlurEffect.Style
    }

    /// A content view that keeps its own size and stays centered in the HUD, moved by `offset`.
    ///
    /// Setting `center` in `layoutSubviews()` positions each view by its bounds and preserves subpixel offsets.
    struct Item {
        let view: UIView
        let offset: CGPoint
    }

    /// The content of one visible HUD, in back-to-front order. The HUD owns these views and removes them together.
    struct Presentation {
        let items: [Item]
    }

    private func present(_ type: SimpleHUDType, at container: UIView, appearance: Appearance) {
        var items: [Item] = []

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
        }

        self.presentation = Presentation(items: items)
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
}

#endif
