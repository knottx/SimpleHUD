//
//  SimpleHUDTests.swift
//  SimpleHUDTests
//
//  Created by Visarut Tippun on 12/12/2026.
//  Copyright © 2026 Visarut Tippun. All rights reserved.
//

#if canImport(UIKit)

import UIKit
import XCTest
@testable import SimpleHUD

@MainActor
final class SimpleHUDTests: XCTestCase {
    // MARK: - Show and dismiss

    func testShowReplacesTheVisibleHUDAndOneDismissHidesIt() {
        let container = self.makeContainer()
        let hud = SimpleHUD()

        hud.show(at: container)
        let firstViews = hud.subviews
        hud.show(at: container, type: .circleStroke)

        XCTAssertTrue(hud.superview === container)
        XCTAssertEqual(hud.subviews.count, 2, "bezel and indicator of the new HUD only")
        XCTAssertTrue(firstViews.allSatisfy { $0.superview == nil }, "the replaced HUD's views must be removed")
        XCTAssertFalse(hud.subviews.contains { $0 is UIActivityIndicatorView })

        hud.dismiss()
        XCTAssertNil(hud.superview, "one dismiss must hide the HUD")
        XCTAssertTrue(hud.subviews.isEmpty)
        XCTAssertNil(hud.presentation)

        hud.dismiss()
        XCTAssertNil(hud.superview, "dismissing a hidden HUD does nothing")
    }

    func testDismissFollowedByShowKeepsTheNewHUD() {
        let container = self.makeContainer()
        let hud = SimpleHUD()

        hud.show(at: container)
        hud.dismiss()
        XCTAssertNil(hud.superview, "dismiss must remove the HUD immediately")

        hud.show(at: container, type: .threeDots)
        self.spinMainRunLoop()

        XCTAssertTrue(hud.superview === container, "a queued dismissal must not remove the newer HUD")
        XCTAssertEqual(hud.subviews.count, 2)
    }

    func testShowMovesTheHUDToANewContainer() {
        let first = self.makeContainer()
        let second = self.makeContainer()
        let hud = SimpleHUD()

        hud.show(at: first)
        hud.show(at: second, type: .icon(UIImage(systemName: "checkmark")))

        XCTAssertTrue(hud.superview === second)
        XCTAssertFalse(first.subviews.contains(hud))
        XCTAssertEqual(hud.subviews.count, 2, "bezel and icon")
    }

    // MARK: - Progress

    func testRepeatedProgressUpdatesKeepOneVisibleRingAndLabel() throws {
        let container = self.makeContainer()
        let hud = SimpleHUD()

        hud.show(at: container, type: .progress(value: 0.25))
        let indicator = try XCTUnwrap(hud.presentation?.progress)
        let visibleViews = hud.subviews
        XCTAssertEqual(indicator.label.text, "25%")

        for (value, text) in [(CGFloat(0.5), "50%"), (0.75, "75%"), (1, "100%")] {
            self.spinMainRunLoop()
            hud.show(at: container, type: .progress(value: value))

            XCTAssertTrue(hud.superview === container, "the HUD must stay visible between updates")
            XCTAssertTrue(hud.presentation?.progress === indicator, "updates must reuse the visible indicator")
            XCTAssertEqual(hud.subviews, visibleViews, "no stale or duplicate ring/label views")
            XCTAssertEqual(indicator.label.text, text)
            XCTAssertEqual(indicator.ringLayer.strokeEnd, value, "ring and label must show the same value")
        }

        self.spinMainRunLoop()
        XCTAssertTrue(hud.superview === container)

        hud.dismiss()
        XCTAssertNil(hud.superview, "one dismiss hides the progress HUD after any number of updates")
    }

    func testProgressWithANewAppearanceRebuildsTheIndicator() throws {
        let container = self.makeContainer()
        let hud = SimpleHUD()

        hud.show(at: container, type: .progress(value: 0.2), tintColor: .red)
        let first = try XCTUnwrap(hud.presentation?.progress)
        hud.show(at: container, type: .progress(value: 0.3), tintColor: .blue)
        let second = try XCTUnwrap(hud.presentation?.progress)

        XCTAssertFalse(first === second)
        XCTAssertEqual(second.label.textColor, .blue)
        XCTAssertEqual(second.label.text, "30%")
        XCTAssertEqual(hud.subviews.count, 3, "the old ring and label are removed")
    }

    func testInvalidProgressValuesAreClampedBeforeFormatting() throws {
        let container = self.makeContainer()
        let hud = SimpleHUD()
        let cases: [(input: CGFloat, value: CGFloat, text: String)] = [(.nan, 0, "0%"),
                                                                       (.infinity, 1, "100%"),
                                                                       (-.infinity, 0, "0%"),
                                                                       (1.5, 1, "100%"),
                                                                       (-0.5, 0, "0%"),
                                                                       (.signalingNaN, 0, "0%"),
                                                                       (0.5, 0.5, "50%")]

        // Each value as the first progress of a fresh HUD.
        for testCase in cases {
            hud.show(at: container, type: .progress(value: testCase.input))
            let indicator = try XCTUnwrap(hud.presentation?.progress)
            XCTAssertEqual(indicator.label.text, testCase.text, "fresh HUD, input \(testCase.input)")
            XCTAssertEqual(indicator.ringLayer.strokeEnd, testCase.value, "fresh HUD, input \(testCase.input)")
            hud.dismiss()
        }

        // The same values as in-place updates of a visible HUD.
        hud.show(at: container, type: .progress(value: 0.5))
        let indicator = try XCTUnwrap(hud.presentation?.progress)
        for testCase in cases {
            hud.show(at: container, type: .progress(value: testCase.input))
            XCTAssertTrue(hud.presentation?.progress === indicator)
            XCTAssertEqual(indicator.value, testCase.value, "update, input \(testCase.input)")
            XCTAssertEqual(indicator.label.text, testCase.text, "update, input \(testCase.input)")
            XCTAssertEqual(indicator.ringLayer.strokeEnd, testCase.value, "update, input \(testCase.input)")
        }
    }

    // MARK: - Layout

    func testHUDCoversAnOffsetContainerAndCentersContentAfterResize() {
        let parent = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let container = UIView(frame: CGRect(x: 30, y: 120, width: 200, height: 300))
        parent.addSubview(container)
        let hud = SimpleHUD()

        hud.show(at: container, type: .activityIndicator, bezelsSize: CGSize(width: 90, height: 70))
        let views = hud.subviews
        XCTAssertEqual(views.count, 2)

        for frame in [container.frame, CGRect(x: 10, y: 40, width: 320, height: 240)] {
            container.frame = frame
            parent.layoutIfNeeded()

            XCTAssertEqual(hud.frame, container.bounds, "the HUD must cover exactly the container")
            let center = CGPoint(x: container.bounds.midX, y: container.bounds.midY)
            XCTAssertEqual(hud.convert(views[0].center, to: container), center, "bezel, container \(frame)")
            XCTAssertEqual(views[0].bounds.size, CGSize(width: 90, height: 70))
            XCTAssertEqual(hud.convert(views[1].center, to: container),
                           CGPoint(x: center.x + 1.5, y: center.y + 1.5),
                           "activity indicator keeps its 1.5 pt optical offset, container \(frame)")
        }
    }

    func testProgressContentIsCenteredInTheContainer() {
        let parent = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let container = UIView(frame: CGRect(x: 50, y: 200, width: 250, height: 180))
        parent.addSubview(container)
        let hud = SimpleHUD()

        hud.show(at: container, type: .progress(value: 0.5), withBezels: false)
        parent.layoutIfNeeded()

        let center = CGPoint(x: container.bounds.midX, y: container.bounds.midY)
        XCTAssertEqual(hud.subviews.count, 2, "ring and label without a bezel")
        for view in hud.subviews {
            XCTAssertEqual(hud.convert(view.center, to: container), center)
        }
    }

    func testHUDInAScrollViewStaysOverTheVisibleArea() {
        let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        scrollView.contentSize = CGSize(width: 320, height: 2000)
        scrollView.contentOffset = CGPoint(x: 0, y: 600)
        let hud = SimpleHUD()

        hud.show(at: scrollView)
        scrollView.layoutIfNeeded()
        XCTAssertEqual(hud.frame, scrollView.bounds)

        scrollView.contentOffset = CGPoint(x: 0, y: 900)
        scrollView.layoutIfNeeded()
        XCTAssertEqual(hud.frame, scrollView.bounds)
        XCTAssertEqual(scrollView.contentSize, CGSize(width: 320, height: 2000), "the HUD must not resize the content")
    }

    // MARK: - Defaults

    func testDefaultAppearance() {
        let hud = SimpleHUD()
        XCTAssertEqual(hud.backgroundColor, UIColor.black.withAlphaComponent(0.2))
        XCTAssertEqual(SimpleHUD.percentText(for: 0.5), "50%")
    }

    // MARK: - Helpers

    private func makeContainer() -> UIView {
        UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
    }

    /// Lets queued main-queue work run, so a deferred dismissal would have a chance to act.
    private func spinMainRunLoop(for interval: TimeInterval = 0.05) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: interval))
    }
}

#endif
