//
//  QuailModels.swift
//  QuailKeep
//
//  Codable data structures persisted as JSON in UserDefaults.
//

import Foundation

// MARK: - Covey (a quail flock)

struct Covey: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var line: QuailLine
    var purpose: QuailPurpose
    var setup: SetupType
    var count: Int
    var hatchDate: Date          // hatch or placement date — drives the cycle
    var areaCm2: Double          // total floor/cage area for this covey
    var avgWeightG: Double = 0   // latest known average weight
    var photoFile: String? = nil
    var notes: String = ""
    var createdAt: Date = Date()
}

// MARK: - Egg collection

struct EggLog: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var coveyID: UUID
    var date: Date
    var count: Int
}

// MARK: - Weight sample

struct WeightLog: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var coveyID: UUID
    var date: Date
    var avgGrams: Double
}

// MARK: - Incubation batch

struct IncubationBatch: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var line: QuailLine
    var eggCount: Int
    var setDate: Date
    var turnsPerDay: Int = 4
    var status: IncubationStatus = .active
    var hatchedCount: Int = 0
    var notes: String = ""

    /// Lockdown = stop turning, raise humidity. Quail lock down ~3 days before hatch.
    var lockdownDay: Int { max(1, line.preset.incubationDays - 3) }
    var totalDays: Int { line.preset.incubationDays }
    var lockdownDate: Date { Calendar.current.date(byAdding: .day, value: lockdownDay, to: setDate) ?? setDate }
    var hatchDate: Date { Calendar.current.date(byAdding: .day, value: totalDays, to: setDate) ?? setDate }
}

// MARK: - Sale record

struct SaleRecord: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var kind: SaleKind
    var quantity: Int
    var unitPrice: Double
    var date: Date
    var note: String = ""
    var total: Double { Double(quantity) * unitPrice }
}

// MARK: - Daily check

struct DailyCheck: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var coveyID: UUID
    var date: Date
    var feedWater: Bool = false
    var temperatureOK: Bool = false
    var cleanCage: Bool = false
    var eggsCollected: Bool = false
    var noPecking: Bool = false

    var allDone: Bool { feedWater && temperatureOK && cleanCage && eggsCollected && noPecking }
    var doneCount: Int {
        [feedWater, temperatureOK, cleanCage, eggsCollected, noPecking].filter { $0 }.count
    }
}

// MARK: - Photo note

struct PhotoNote: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var coveyID: UUID?           // nil = general
    var fileName: String
    var caption: String
    var date: Date = Date()
}

// MARK: - History event

struct HistoryEvent: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var kind: HistoryKind
    var title: String
    var detail: String
    var date: Date = Date()
}
