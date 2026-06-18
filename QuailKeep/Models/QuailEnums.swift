//
//  QuailEnums.swift
//  QuailKeep
//
//  Core enums + the quail line-preset table (the biological heart of the app).
//

import SwiftUI

// MARK: - Purpose

enum QuailPurpose: String, Codable, CaseIterable, Identifiable {
    case eggs, meat, breeding, mixed
    var id: String { rawValue }
    var title: String {
        switch self {
        case .eggs: return "Eggs"
        case .meat: return "Meat"
        case .breeding: return "Breeding"
        case .mixed: return "Mixed"
        }
    }
    var icon: String {
        switch self {
        case .eggs: return "oval.fill"
        case .meat: return "fork.knife"
        case .breeding: return "heart.fill"
        case .mixed: return "circle.grid.2x2.fill"
        }
    }
    var blurb: String {
        switch self {
        case .eggs: return "Maximise daily lay rate and egg output."
        case .meat: return "Push weight gain toward a fast carcass turnover."
        case .breeding: return "Hatch quality stock — fertility and incubation focus."
        case .mixed: return "Balance eggs and meat from one covey."
        }
    }
}

// MARK: - Line / species

enum QuailLine: String, Codable, CaseIterable, Identifiable {
    case coturnix, jumbo, button, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .coturnix: return "Coturnix"
        case .jumbo: return "Jumbo"
        case .button: return "Button"
        case .other: return "Other"
        }
    }
    var longTitle: String {
        switch self {
        case .coturnix: return "Coturnix (Japanese)"
        case .jumbo: return "Jumbo Coturnix"
        case .button: return "Button (King)"
        case .other: return "Other / Custom"
        }
    }
    var preset: LinePreset {
        switch self {
        case .coturnix:
            return LinePreset(maturityDays: 42, targetLayRate: 0.80, adultWeightG: 180,
                              carcassWeightG: 110, eggsPerYear: 280,
                              starterProtein: 28, growerProtein: 24, layerProtein: 20,
                              dailyFeedG: 22, incubationDays: 17,
                              cageCm2PerBird: 130, floorCm2PerBird: 250)
        case .jumbo:
            return LinePreset(maturityDays: 45, targetLayRate: 0.70, adultWeightG: 350,
                              carcassWeightG: 230, eggsPerYear: 260,
                              starterProtein: 28, growerProtein: 24, layerProtein: 20,
                              dailyFeedG: 30, incubationDays: 17,
                              cageCm2PerBird: 180, floorCm2PerBird: 320)
        case .button:
            return LinePreset(maturityDays: 84, targetLayRate: 0.50, adultWeightG: 45,
                              carcassWeightG: 0, eggsPerYear: 150,
                              starterProtein: 24, growerProtein: 20, layerProtein: 18,
                              dailyFeedG: 8, incubationDays: 16,
                              cageCm2PerBird: 100, floorCm2PerBird: 180)
        case .other:
            return LinePreset(maturityDays: 42, targetLayRate: 0.75, adultWeightG: 200,
                              carcassWeightG: 120, eggsPerYear: 250,
                              starterProtein: 26, growerProtein: 22, layerProtein: 20,
                              dailyFeedG: 22, incubationDays: 17,
                              cageCm2PerBird: 140, floorCm2PerBird: 260)
        }
    }
}

/// All biological norms for a line — recalculated for quail, not chicken.
struct LinePreset {
    let maturityDays: Int          // point of lay (~6 weeks for Coturnix)
    let targetLayRate: Double      // 0...1, quail lay nearly daily
    let adultWeightG: Double
    let carcassWeightG: Double     // 0 = not a meat line
    let eggsPerYear: Int
    let starterProtein: Int        // % — much higher than chicken
    let growerProtein: Int
    let layerProtein: Int
    let dailyFeedG: Double          // per bird, adult
    let incubationDays: Int         // 16–18 days
    let cageCm2PerBird: Double      // recommended floor area in cages
    let floorCm2PerBird: Double     // recommended in floor pens
}

// MARK: - Setup

enum SetupType: String, Codable, CaseIterable, Identifiable {
    case cage, floor
    var id: String { rawValue }
    var title: String { self == .cage ? "Cages" : "Floor pens" }
    var icon: String { self == .cage ? "square.grid.3x3.fill" : "square.dashed" }
    func recommendedCm2(for line: QuailLine) -> Double {
        self == .cage ? line.preset.cageCm2PerBird : line.preset.floorCm2PerBird
    }
}

// MARK: - Cycle stage

enum CycleStage: String, Codable, CaseIterable, Identifiable {
    case brooding, growing, maturing, laying, finishing
    var id: String { rawValue }
    var title: String {
        switch self {
        case .brooding: return "Brooding"
        case .growing: return "Growing"
        case .maturing: return "Maturing"
        case .laying: return "Laying"
        case .finishing: return "Finishing"
        }
    }
    var icon: String {
        switch self {
        case .brooding: return "thermometer.sun.fill"
        case .growing: return "leaf.fill"
        case .maturing: return "hourglass"
        case .laying: return "oval.fill"
        case .finishing: return "fork.knife"
        }
    }
    var color: Color {
        switch self {
        case .brooding: return QK.warn
        case .growing: return QK.olive
        case .maturing: return QK.primary
        case .laying: return QK.statusOK
        case .finishing: return QK.quailBrown
        }
    }
    var advice: String {
        switch self {
        case .brooding: return "Keep brooder warm, 28%+ protein starter, draft-free, watch for piling."
        case .growing: return "Step protein down to grower, give space, watch density and pecking."
        case .maturing: return "Point of lay is near — switch to layer feed and add light/calcium."
        case .laying: return "Collect eggs daily, hold protein high, keep cool to protect lay rate."
        case .finishing: return "Target carcass weight reached — plan slaughter for fast turnover."
        }
    }
}

// MARK: - Feed phase

enum FeedPhase: String, Codable, CaseIterable, Identifiable {
    case starter, grower, layer, finisher
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    func proteinTarget(for line: QuailLine) -> Int {
        switch self {
        case .starter: return line.preset.starterProtein
        case .grower: return line.preset.growerProtein
        case .layer: return line.preset.layerProtein
        case .finisher: return line.preset.growerProtein
        }
    }
    var color: Color {
        switch self {
        case .starter: return QK.danger
        case .grower: return QK.warn
        case .layer: return QK.statusOK
        case .finisher: return QK.quailBrown
        }
    }
}

// MARK: - Risk levels

enum RiskLevel: String, Codable {
    case normal, attention, risk
    var title: String {
        switch self {
        case .normal: return "Normal"
        case .attention: return "Attention"
        case .risk: return "At risk"
        }
    }
    var color: Color {
        switch self {
        case .normal: return QK.statusOK
        case .attention: return QK.warn
        case .risk: return QK.danger
        }
    }
}

// MARK: - Sales

enum SaleKind: String, Codable, CaseIterable, Identifiable {
    case eggs, carcass
    var id: String { rawValue }
    var title: String { self == .eggs ? "Eggs" : "Carcasses" }
    var unit: String { self == .eggs ? "eggs" : "birds" }
    var icon: String { self == .eggs ? "oval.fill" : "fork.knife" }
}

// MARK: - Incubation status

enum IncubationStatus: String, Codable, CaseIterable, Identifiable {
    case active, hatched, cancelled
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .active: return QK.primary
        case .hatched: return QK.statusOK
        case .cancelled: return QK.textMuted
        }
    }
}

// MARK: - Theme preference

enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - History event kinds

enum HistoryKind: String, Codable {
    case coveyStarted, eggsLogged, feedPhase, weight, incubationSet, hatched, sold, check, density
    var icon: String {
        switch self {
        case .coveyStarted: return "plus.circle.fill"
        case .eggsLogged: return "oval.fill"
        case .feedPhase: return "leaf.fill"
        case .weight: return "scalemass.fill"
        case .incubationSet: return "timer"
        case .hatched: return "sparkles"
        case .sold: return "dollarsign.circle.fill"
        case .check: return "checkmark.seal.fill"
        case .density: return "exclamationmark.triangle.fill"
        }
    }
    var color: Color {
        switch self {
        case .coveyStarted: return QK.primary
        case .eggsLogged: return QK.statusOK
        case .feedPhase: return QK.olive
        case .weight: return QK.quailBrown
        case .incubationSet: return QK.primary
        case .hatched: return QK.statusOK
        case .sold: return QK.statusOK
        case .check: return QK.olive
        case .density: return QK.danger
        }
    }
}
