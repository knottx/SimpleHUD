//
//  SimpleHUD.swift
//  SimpleHUD
//
//  Created by Visarut Tippun on 12/12/2026.
//  Copyright © 2026 Visarut Tippun. All rights reserved.
//

#if canImport(UIKit)

import UIKit

@MainActor
public class SimpleHUD: UIView {
    public convenience init() {
        self.init(frame: .zero)
        self.backgroundColor = UIColor.black.withAlphaComponent(0.2)
    }
}

#endif
