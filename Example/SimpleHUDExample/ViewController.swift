//
//  ViewController.swift
//  SimpleHUDExample
//
//  Created by Visarut Tippun on 12/12/2026.
//  Copyright © 2026 Visarut Tippun. All rights reserved.
//

import SimpleHUD
import UIKit

/// Demonstrates every HUD style through the public API, as documented in the README.
final class ViewController: UIViewController {
    var simpleHUD: SimpleHUD = .init()

    /// A container that is offset inside the screen, to show that the HUD is centered in the view it is shown at.
    private let cardView = UIView()
    private var demoTask: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = "SimpleHUD"
        self.view.backgroundColor = .systemBackground

        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 8

        stackView.addArrangedSubview(self.makeHeader("HUD"))
        let styles: [(String, SimpleHUDType)] = [("activityIndicator", .activityIndicator),
                                                 ("circleStroke", .circleStroke),
                                                 ("circleRotateChase", .circleRotateChase),
                                                 ("circleSpinFade", .circleSpinFade),
                                                 ("threeDots", .threeDots),
                                                 ("fiveBars", .fiveBars),
                                                 ("icon", .icon(UIImage(systemName: "checkmark")))]
        for (title, type) in styles {
            stackView.addArrangedSubview(self.makeButton(title) { [weak self] in
                guard let self else { return }
                self.showBriefly(at: self.view, type: type)
            })
        }
        stackView.addArrangedSubview(self.makeButton("progress") { [weak self] in
            self?.showProgress()
        })

        stackView.addArrangedSubview(self.makeHeader("Offset container"))
        self.cardView.backgroundColor = .secondarySystemBackground
        self.cardView.layer.cornerRadius = 12
        self.cardView.heightAnchor.constraint(equalToConstant: 160).isActive = true
        stackView.addArrangedSubview(self.cardView)
        stackView.addArrangedSubview(self.makeButton("HUD in the card") { [weak self] in
            guard let self else { return }
            self.showBriefly(at: self.cardView, type: .circleSpinFade, withBezels: false)
        })

        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stackView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stackView)
        self.view.addSubview(scrollView)
        let content = scrollView.contentLayoutGuide
        let frame = scrollView.frameLayoutGuide
        NSLayoutConstraint.activate([scrollView.topAnchor.constraint(equalTo: self.view.topAnchor),
                                     scrollView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
                                     scrollView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
                                     scrollView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
                                     stackView.topAnchor.constraint(equalTo: content.topAnchor, constant: 16),
                                     stackView.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),
                                     stackView.leadingAnchor.constraint(equalTo: frame.leadingAnchor, constant: 20),
                                     stackView.trailingAnchor.constraint(equalTo: frame.trailingAnchor, constant: -20)])
    }

    /// Shows `type` for 1.5 seconds.
    private func showBriefly(at container: UIView, type: SimpleHUDType, withBezels: Bool = true) {
        self.run { [weak self] in
            guard let self else { return }
            self.simpleHUD.show(at: container, type: type, tintColor: .systemBlue, withBezels: withBezels)
            try await Task.sleep(nanoseconds: 1_500_000_000)
            self.simpleHUD.dismiss()
        }
    }

    /// Feeds the progress HUD from 0% to 100%, then dismisses it.
    private func showProgress() {
        self.run { [weak self] in
            guard let self else { return }
            for step in 0...20 {
                self.simpleHUD.show(at: self.view, type: .progress(value: CGFloat(step) / 20), tintColor: .systemBlue)
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            self.simpleHUD.dismiss()
        }
    }

    /// Runs one demo at a time. Starting a demo cancels the previous one, so its pending `dismiss()` can't hide
    /// the new HUD.
    private func run(_ demo: @escaping @MainActor () async throws -> Void) {
        self.demoTask?.cancel()
        self.demoTask = Task { try? await demo() }
    }

    private func makeHeader(_ title: String) -> UILabel {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .headline)
        return label
    }

    private func makeButton(_ title: String, action: @escaping @MainActor () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.tinted()
        configuration.title = title
        return UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
    }
}
