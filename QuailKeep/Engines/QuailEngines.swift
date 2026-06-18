//
//  QuailEngines.swift
//  QuailKeep
//
//  Pure, testable business logic — every norm recalculated for quail biology.
//

import Foundation
import SwiftUI

// MARK: - Helpers

enum QKMath {
    static func daysBetween(_ from: Date, _ to: Date) -> Int {
        let cal = Calendar.current
        let a = cal.startOfDay(for: from)
        let b = cal.startOfDay(for: to)
        return cal.dateComponents([.day], from: a, to: b).day ?? 0
    }
}

// MARK: - Cycle engine

enum CycleEngine {
    static func ageDays(_ covey: Covey, now: Date = Date()) -> Int {
        max(0, QKMath.daysBetween(covey.hatchDate, now))
    }
    static func ageWeeks(_ covey: Covey, now: Date = Date()) -> Double {
        Double(ageDays(covey, now: now)) / 7.0
    }

    static func stage(_ covey: Covey, now: Date = Date()) -> CycleStage {
        let age = ageDays(covey, now: now)
        let maturity = covey.line.preset.maturityDays
        if age <= 14 { return .brooding }
        if covey.purpose == .meat {
            // Meat birds finish toward carcass weight after the growing window.
            return age >= 28 ? .finishing : .growing
        }
        if age < maturity - 7 { return .growing }
        if age < maturity { return .maturing }
        return .laying
    }

    static func daysToPointOfLay(_ covey: Covey, now: Date = Date()) -> Int {
        max(0, covey.line.preset.maturityDays - ageDays(covey, now: now))
    }

    static func progressToMaturity(_ covey: Covey, now: Date = Date()) -> Double {
        let m = Double(covey.line.preset.maturityDays)
        guard m > 0 else { return 1 }
        return min(1, Double(ageDays(covey, now: now)) / m)
    }

    /// Total accelerated cycle length in weeks for the timeline display.
    static func totalCycleWeeks(_ covey: Covey) -> Int {
        switch covey.purpose {
        case .meat: return 8
        default: return max(8, covey.line.preset.maturityDays / 7 + 4)
        }
    }
}

// MARK: - Lay engine

struct LayResult {
    let rate: Double          // 0...1
    let target: Double
    let status: RiskLevel
    let advisory: String?
}

enum LayEngine {
    static func evaluate(eggsToday: Int, count: Int, line: QuailLine) -> LayResult {
        guard count > 0 else {
            return LayResult(rate: 0, target: line.preset.targetLayRate, status: .normal, advisory: nil)
        }
        let rate = min(1.0, Double(eggsToday) / Double(count))
        let target = line.preset.targetLayRate
        let status: RiskLevel
        if rate >= target * 0.9 { status = .normal }
        else if rate >= target * 0.7 { status = .attention }
        else { status = .risk }
        var advisory: String? = nil
        if status != .normal {
            advisory = "Lay rate is below the \(Int(target*100))% quail target. Check protein (≥\(line.preset.layerProtein)%), light (14–16 h) and heat — all three knock quail off lay fast."
        }
        return LayResult(rate: rate, target: target, status: status, advisory: advisory)
    }

    /// Eggs expected per day at the line's target for a covey of laying age.
    static func expectedDaily(count: Int, line: QuailLine) -> Int {
        Int((Double(count) * line.preset.targetLayRate).rounded())
    }
}

// MARK: - Feed engine

struct FeedResult {
    let phase: FeedPhase
    let proteinTarget: Int
    let dailyKg: Double
    let weeklyKg: Double
    let warning: String?
}

enum FeedEngine {
    static func phase(_ covey: Covey, now: Date = Date()) -> FeedPhase {
        let age = CycleEngine.ageDays(covey, now: now)
        if age <= 14 { return .starter }
        if covey.purpose == .meat { return .finisher }
        if age < covey.line.preset.maturityDays { return .grower }
        return .layer
    }

    /// Per-bird feed scales up with age (chicks eat far less than adults).
    static func perBirdDailyG(_ covey: Covey, now: Date = Date()) -> Double {
        let full = covey.line.preset.dailyFeedG
        let age = CycleEngine.ageDays(covey, now: now)
        if age <= 7 { return full * 0.35 }
        if age <= 14 { return full * 0.55 }
        if age <= 28 { return full * 0.8 }
        return full
    }

    static func evaluate(_ covey: Covey, currentProtein: Int?, now: Date = Date()) -> FeedResult {
        let ph = phase(covey, now: now)
        let target = ph.proteinTarget(for: covey.line)
        let daily = perBirdDailyG(covey, now: now) * Double(covey.count) / 1000.0
        var warning: String? = nil
        if let cur = currentProtein, cur < target - 1 {
            warning = "Feed protein (\(cur)%) is under the \(target)% target for \(ph.title). Low protein in quail means falling lay rate and cannibalism — step the feed up."
        }
        return FeedResult(phase: ph, proteinTarget: target, dailyKg: daily, weeklyKg: daily * 7, warning: warning)
    }
}

// MARK: - Incubation engine

struct IncubationProgress {
    let dayIndex: Int          // 1-based day in incubation
    let totalDays: Int
    let daysToHatch: Int
    let inLockdown: Bool
    let phaseText: String
    let progress: Double
    let tempC: Double
    let humidity: String
}

enum IncubationEngine {
    static func progress(_ batch: IncubationBatch, now: Date = Date()) -> IncubationProgress {
        let elapsed = QKMath.daysBetween(batch.setDate, now)
        let dayIndex = min(batch.totalDays, max(0, elapsed)) + 1
        let daysToHatch = max(0, batch.totalDays - elapsed)
        let inLockdown = elapsed >= batch.lockdownDay
        let phaseText: String
        let tempC: Double
        let humidity: String
        if elapsed >= batch.totalDays {
            phaseText = "Hatch window — keep the lid closed"
            tempC = 37.2; humidity = "65–70%"
        } else if inLockdown {
            phaseText = "Lockdown — stop turning, raise humidity"
            tempC = 37.2; humidity = "65–70%"
        } else {
            phaseText = "Turning \(batch.turnsPerDay)×/day"
            tempC = 37.5; humidity = "45–55%"
        }
        let progress = batch.totalDays > 0 ? min(1, Double(elapsed) / Double(batch.totalDays)) : 0
        return IncubationProgress(dayIndex: min(dayIndex, batch.totalDays),
                                  totalDays: batch.totalDays,
                                  daysToHatch: daysToHatch,
                                  inLockdown: inLockdown,
                                  phaseText: phaseText,
                                  progress: progress,
                                  tempC: tempC,
                                  humidity: humidity)
    }
}

// MARK: - Density engine

struct DensityResult {
    let cm2PerBird: Double
    let recommended: Double
    let status: RiskLevel
    let maxBirds: Int
    let overBy: Int
    let advisory: String
}

enum DensityEngine {
    static func evaluate(_ covey: Covey) -> DensityResult {
        let recommended = covey.setup.recommendedCm2(for: covey.line)
        let perBird = covey.count > 0 ? covey.areaCm2 / Double(covey.count) : recommended
        let status: RiskLevel
        if perBird >= recommended { status = .normal }
        else if perBird >= recommended * 0.8 { status = .attention }
        else { status = .risk }
        let maxBirds = recommended > 0 ? Int(covey.areaCm2 / recommended) : covey.count
        let overBy = max(0, covey.count - maxBirds)
        let advisory: String
        switch status {
        case .normal:
            advisory = "Stocking is within the quail comfort range. Keep watching for any pecking."
        case .attention:
            advisory = "Getting tight. Quail crowd fast — add area or thin the covey before pecking starts."
        case .risk:
            advisory = "Overcrowded. High risk of cannibalism, feather pecking and heat stress — split the covey: remove ~\(overBy) birds or add space."
        }
        return DensityResult(cm2PerBird: perBird, recommended: recommended,
                             status: status, maxBirds: maxBirds, overBy: overBy, advisory: advisory)
    }
}

// MARK: - Heat engine

struct HeatResult {
    let targetC: Double
    let isBrooding: Bool
    let advisory: String
    let status: RiskLevel
}

enum HeatEngine {
    /// Brooder temperature curve: ~35 °C week 1, dropping ~3 °C/week to ambient comfort.
    static func target(_ covey: Covey, now: Date = Date()) -> HeatResult {
        let weeks = Int(CycleEngine.ageWeeks(covey, now: now))
        let brooding = CycleEngine.ageDays(covey, now: now) <= 21
        let targetC = brooding ? max(24, 35 - Double(weeks) * 3) : 22
        let advisory: String
        let status: RiskLevel
        if brooding {
            advisory = "Brooding: hold \(Int(targetC)) °C under the lamp, draft-free. Chicks panting or piling away from the heat = too hot; huddling = too cold."
            status = .attention
        } else {
            advisory = "Adults are heat-sensitive: keep 18–24 °C, ventilate without a direct draft. Above 30 °C lay rate drops and heat stress sets in."
            status = .normal
        }
        return HeatResult(targetC: targetC, isBrooding: brooding, advisory: advisory, status: status)
    }
}

// MARK: - Weight / meat engine

struct WeightResult {
    let current: Double
    let target: Double
    let progress: Double
    let adgGrams: Double         // average daily gain
    let daysToTarget: Int
    let isMeatLine: Bool
}

enum WeightEngine {
    static func evaluate(_ covey: Covey, logs: [WeightLog], now: Date = Date()) -> WeightResult {
        let target = covey.line.preset.adultWeightG
        let sorted = logs.sorted { $0.date < $1.date }
        let current = sorted.last?.avgGrams ?? covey.avgWeightG
        var adg: Double = 0
        if let first = sorted.first, let last = sorted.last, sorted.count >= 2 {
            let days = max(1, QKMath.daysBetween(first.date, last.date))
            adg = (last.avgGrams - first.avgGrams) / Double(days)
        } else {
            // Estimate from age if no history.
            let age = max(1, CycleEngine.ageDays(covey, now: now))
            adg = current > 0 ? current / Double(age) : 0
        }
        let progress = target > 0 ? min(1, current / target) : 0
        let remaining = max(0, target - current)
        let daysToTarget = adg > 0 ? Int((remaining / adg).rounded()) : 0
        return WeightResult(current: current, target: target, progress: progress,
                            adgGrams: adg, daysToTarget: daysToTarget,
                            isMeatLine: covey.line.preset.carcassWeightG > 0)
    }
}

// MARK: - Sales / cost engine

struct SalesResult {
    let revenue: Double
    let eggsSold: Int
    let carcassesSold: Int
    let feedCost: Double
    let margin: Double
    let costPerEgg: Double
}

enum SalesEngine {
    static func evaluate(sales: [SaleRecord], feedKgUsed: Double, feedPricePerKg: Double, eggsCollected: Int) -> SalesResult {
        let revenue = sales.reduce(0) { $0 + $1.total }
        let eggsSold = sales.filter { $0.kind == .eggs }.reduce(0) { $0 + $1.quantity }
        let carcasses = sales.filter { $0.kind == .carcass }.reduce(0) { $0 + $1.quantity }
        let feedCost = feedKgUsed * feedPricePerKg
        let margin = revenue - feedCost
        let costPerEgg = eggsCollected > 0 ? feedCost / Double(eggsCollected) : 0
        return SalesResult(revenue: revenue, eggsSold: eggsSold, carcassesSold: carcasses,
                           feedCost: feedCost, margin: margin, costPerEgg: costPerEgg)
    }
}
