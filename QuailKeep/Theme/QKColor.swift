//
//  QKColor.swift
//  QuailKeep
//
//  Color hex parsing + adaptive (light/dark) palette for the speckled-quail theme.
//

import SwiftUI
import UIKit

extension Color {
    /// Initialise a Color from a hex string like "#FAF4E8" or "FAF4E8".
    init(hex: String) {
        let trimmed = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: trimmed).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch trimmed.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

/// Build an adaptive Color that resolves differently in light/dark mode.
/// iOS 13+ supports UIColor(dynamicProvider:), so this works on the iOS-14 deploy target.
private func adaptive(_ light: String, _ dark: String) -> Color {
    Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(Color(hex: dark))
            : UIColor(Color(hex: light))
    })
}

/// Central palette. Light-dominant beige/speckled with amber + olive accents.
/// Every token is adaptive so theme switching (light/dark/system) repaints the whole app.
enum QK {
    // Backgrounds
    static let bg          = adaptive("#FAF4E8", "#1E1810")
    static let bgSecondary = adaptive("#F2E7D2", "#261F14")
    static let bgDepth     = adaptive("#E9DBC0", "#15110A")

    // Cards
    static let card        = adaptive("#FFFFFF", "#2A2316")
    static let cardHover   = adaptive("#FAF4E8", "#322816")
    static let border      = adaptive("#E6D8BC", "#3A3020")
    static let divider     = adaptive("#EEE1C8", "#332B1C")

    // Primary — warm amber
    static let primary     = adaptive("#D99A36", "#E0A640")
    static let primaryActive = adaptive("#BB7F1F", "#C98A22")
    static let primaryGlow = adaptive("#F0BD60", "#F0BD60")

    // Secondary accent — muted olive
    static let olive       = adaptive("#8A8A3C", "#A3A34C")
    static let oliveGlow   = adaptive("#B3B35A", "#C2C26A")

    // Third accent — quail brown speckle
    static let quailBrown  = adaptive("#8C6239", "#B07A48")

    // Signal
    static let warn        = adaptive("#F5B400", "#F5B400")
    static let danger      = adaptive("#E5484D", "#EF5B5F")

    // Status
    static let statusOK    = adaptive("#6FB36B", "#74C070")
    static let statusWork  = adaptive("#D99A36", "#E0A640")
    static let statusWarn  = adaptive("#F5B400", "#F5B400")
    static let statusRisk  = adaptive("#E5484D", "#EF5B5F")

    // Text
    static let textMain    = adaptive("#3A2E12", "#F3EAD6")
    static let textSecond  = adaptive("#6E5A2E", "#C9B98E")
    static let textMuted   = adaptive("#A89464", "#8A7A52")

    // On-button text
    static let onPrimary   = adaptive("#3A2806", "#1E1408")
    static let onSecondary = adaptive("#4A3914", "#E8DCC0")
    static let onOlive     = adaptive("#FBFBEC", "#FBFBEC")

    // Effects
    static let amberGlow   = Color(hex: "#D99A36").opacity(0.22)
    static let oliveGlowFx = Color(hex: "#8A8A3C").opacity(0.18)
    static let shadow      = Color(hex: "#785A1E").opacity(0.10)

    // Speckled gradient used across hero surfaces
    static var heroGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [primaryGlow.opacity(0.45), bgSecondary]),
            startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
