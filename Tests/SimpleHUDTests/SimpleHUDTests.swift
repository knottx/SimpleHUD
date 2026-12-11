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
    // MARK: - Defaults

    func testDefaultAppearance() {
        let hud = SimpleHUD()
        XCTAssertEqual(hud.backgroundColor, UIColor.black.withAlphaComponent(0.2))
    }
}

#endif
