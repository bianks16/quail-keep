//
//  QuailStore.swift
//  QuailKeep
//
//  Central observable data store. All data persisted as JSON in UserDefaults.
//

import SwiftUI
import Combine

final class QuailStore: ObservableObject {
    @Published var coveys: [Covey] = []
    @Published var eggLogs: [EggLog] = []
    @Published var weightLogs: [WeightLog] = []
    @Published var batches: [IncubationBatch] = []
    @Published var sales: [SaleRecord] = []
    @Published var checks: [DailyCheck] = []
    @Published var photos: [PhotoNote] = []
    @Published var history: [HistoryEvent] = []

    /// Injected so reminder scheduling can honour the user's toggles.
    weak var settings: AppSettings?

    private let key = "qk_store_v1"

    init() { load() }

    // MARK: - Persistence

    private struct Snapshot: Codable {
        var coveys: [Covey]; var eggLogs: [EggLog]; var weightLogs: [WeightLog]
        var batches: [IncubationBatch]; var sales: [SaleRecord]; var checks: [DailyCheck]
        var photos: [PhotoNote]; var history: [HistoryEvent]
    }

    func save() {
        let snap = Snapshot(coveys: coveys, eggLogs: eggLogs, weightLogs: weightLogs,
                            batches: batches, sales: sales, checks: checks,
                            photos: photos, history: history)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        coveys = snap.coveys; eggLogs = snap.eggLogs; weightLogs = snap.weightLogs
        batches = snap.batches; sales = snap.sales; checks = snap.checks
        photos = snap.photos; history = snap.history
    }

    // MARK: - History

    func log(_ kind: HistoryKind, _ title: String, _ detail: String = "") {
        history.insert(HistoryEvent(kind: kind, title: title, detail: detail), at: 0)
        if history.count > 200 { history = Array(history.prefix(200)) }
    }

    // MARK: - Covey CRUD

    func addCovey(_ covey: Covey) {
        coveys.append(covey)
        log(.coveyStarted, "Started \(covey.name)", "\(covey.count) × \(covey.line.title) · \(covey.purpose.title)")
        if settings?.feedReminderOn == true { NotificationManager.shared.scheduleFeedChange(for: covey) }
        if settings?.densityReminderOn == true { NotificationManager.shared.scheduleDensityAlert(for: covey) }
        save()
    }

    func updateCovey(_ covey: Covey) {
        guard let i = coveys.firstIndex(where: { $0.id == covey.id }) else { return }
        coveys[i] = covey
        if settings?.feedReminderOn == true { NotificationManager.shared.scheduleFeedChange(for: covey) }
        if settings?.densityReminderOn == true { NotificationManager.shared.scheduleDensityAlert(for: covey) }
        save()
    }

    func deleteCovey(_ covey: Covey) {
        coveys.removeAll { $0.id == covey.id }
        eggLogs.removeAll { $0.coveyID == covey.id }
        weightLogs.removeAll { $0.coveyID == covey.id }
        checks.removeAll { $0.coveyID == covey.id }
        ImageStore.delete(covey.photoFile)
        NotificationManager.shared.cancelDensityAlert(covey.id)
        save()
    }

    // MARK: - Egg logs

    func logEggs(coveyID: UUID, count: Int, date: Date = Date()) {
        let day = Calendar.current.startOfDay(for: date)
        if let i = eggLogs.firstIndex(where: { $0.coveyID == coveyID && Calendar.current.isDate($0.date, inSameDayAs: day) }) {
            eggLogs[i].count = count
        } else {
            eggLogs.append(EggLog(coveyID: coveyID, date: day, count: count))
        }
        if let c = coveys.first(where: { $0.id == coveyID }) {
            log(.eggsLogged, "\(count) eggs from \(c.name)")
        }
        save()
    }

    func eggsToday(_ coveyID: UUID) -> Int {
        eggLogs.first { $0.coveyID == coveyID && Calendar.current.isDateInToday($0.date) }?.count ?? 0
    }

    func eggsTodayTotal() -> Int {
        eggLogs.filter { Calendar.current.isDateInToday($0.date) }.reduce(0) { $0 + $1.count }
    }

    func eggLogs(for coveyID: UUID) -> [EggLog] {
        eggLogs.filter { $0.coveyID == coveyID }.sorted { $0.date > $1.date }
    }

    // MARK: - Weight logs

    func logWeight(coveyID: UUID, grams: Double, date: Date = Date()) {
        weightLogs.append(WeightLog(coveyID: coveyID, date: date, avgGrams: grams))
        if let i = coveys.firstIndex(where: { $0.id == coveyID }) {
            coveys[i].avgWeightG = grams
            log(.weight, "Weighed \(coveys[i].name)", String(format: "%.0f g avg", grams))
        }
        save()
    }

    func weightLogs(for coveyID: UUID) -> [WeightLog] {
        weightLogs.filter { $0.coveyID == coveyID }.sorted { $0.date < $1.date }
    }

    // MARK: - Incubation

    func addBatch(_ batch: IncubationBatch) {
        batches.append(batch)
        log(.incubationSet, "Set \(batch.name)", "\(batch.eggCount) eggs · \(batch.totalDays)-day incubation")
        if settings?.hatchReminderOn == true { NotificationManager.shared.scheduleHatch(for: batch) }
        save()
    }

    func updateBatch(_ batch: IncubationBatch) {
        guard let i = batches.firstIndex(where: { $0.id == batch.id }) else { return }
        batches[i] = batch
        if batch.status == .active, settings?.hatchReminderOn == true {
            NotificationManager.shared.scheduleHatch(for: batch)
        } else {
            NotificationManager.shared.cancelHatch(batch.id)
        }
        save()
    }

    func markHatched(_ batch: IncubationBatch, hatched: Int) {
        guard let i = batches.firstIndex(where: { $0.id == batch.id }) else { return }
        batches[i].status = .hatched
        batches[i].hatchedCount = hatched
        NotificationManager.shared.cancelHatch(batch.id)
        log(.hatched, "\(batch.name) hatched", "\(hatched)/\(batch.eggCount) chicks")
        save()
    }

    func deleteBatch(_ batch: IncubationBatch) {
        batches.removeAll { $0.id == batch.id }
        NotificationManager.shared.cancelHatch(batch.id)
        save()
    }

    // MARK: - Sales

    func addSale(_ sale: SaleRecord) {
        sales.append(sale)
        log(.sold, "Sold \(sale.quantity) \(sale.kind.unit)", settings?.money(sale.total) ?? "")
        save()
    }
    func deleteSale(_ sale: SaleRecord) { sales.removeAll { $0.id == sale.id }; save() }

    // MARK: - Daily checks

    func todayCheck(for coveyID: UUID) -> DailyCheck {
        if let c = checks.first(where: { $0.coveyID == coveyID && Calendar.current.isDateInToday($0.date) }) {
            return c
        }
        return DailyCheck(coveyID: coveyID, date: Calendar.current.startOfDay(for: Date()))
    }

    func saveCheck(_ check: DailyCheck) {
        if let i = checks.firstIndex(where: { $0.id == check.id }) {
            checks[i] = check
        } else if let i = checks.firstIndex(where: { $0.coveyID == check.coveyID && Calendar.current.isDateInToday($0.date) }) {
            checks[i] = check
        } else {
            checks.append(check)
        }
        if check.allDone, let c = coveys.first(where: { $0.id == check.coveyID }) {
            log(.check, "Daily check OK — \(c.name)")
        }
        save()
    }

    // MARK: - Photos

    func addPhoto(_ photo: PhotoNote) { photos.insert(photo, at: 0); save() }
    func deletePhoto(_ photo: PhotoNote) {
        ImageStore.delete(photo.fileName)
        photos.removeAll { $0.id == photo.id }
        save()
    }
    func photos(for coveyID: UUID?) -> [PhotoNote] {
        guard let id = coveyID else { return photos }
        return photos.filter { $0.coveyID == id }
    }

    // MARK: - Derived dashboard helpers

    func totalBirds() -> Int { coveys.reduce(0) { $0 + $1.count } }

    func feedTodayKg() -> Double {
        coveys.reduce(0) { $0 + FeedEngine.perBirdDailyG($1) * Double($1.count) / 1000.0 }
    }

    /// Overall lay rate today across laying-age coveys.
    func overallLayRate() -> Double {
        let laying = coveys.filter { CycleEngine.stage($0) == .laying }
        let birds = laying.reduce(0) { $0 + $1.count }
        guard birds > 0 else { return 0 }
        let eggs = laying.reduce(0) { sum, covey in sum + eggsToday(covey.id) }
        return min(1, Double(eggs) / Double(birds))
    }

    /// Soonest upcoming event for the board summary.
    func nextEvent(now: Date = Date()) -> (title: String, date: Date)? {
        var events: [(String, Date)] = []
        for c in coveys {
            let days = CycleEngine.daysToPointOfLay(c, now: now)
            if days > 0, c.purpose != .meat {
                if let d = Calendar.current.date(byAdding: .day, value: days, to: now) {
                    events.append(("\(c.name) point of lay", d))
                }
            }
        }
        for b in batches where b.status == .active {
            if b.hatchDate >= now { events.append(("\(b.name) hatch", b.hatchDate)) }
        }
        return events.sorted { $0.1 < $1.1 }.first.map { (title: $0.0, date: $0.1) }
    }

    func feedKgUsedAllTime() -> Double {
        // Rough cumulative: sum each covey's daily feed × its age in days.
        coveys.reduce(0) { acc, c in
            let days = max(1, CycleEngine.ageDays(c))
            return acc + FeedEngine.perBirdDailyG(c) * Double(c.count) / 1000.0 * Double(days)
        }
    }

    func eggsCollectedAllTime() -> Int { eggLogs.reduce(0) { $0 + $1.count } }

    // MARK: - Reset

    func wipeAll() {
        for c in coveys { ImageStore.delete(c.photoFile) }
        for p in photos { ImageStore.delete(p.fileName) }
        coveys = []; eggLogs = []; weightLogs = []; batches = []
        sales = []; checks = []; photos = []; history = []
        NotificationManager.shared.cancelAll()
        save()
    }
}
