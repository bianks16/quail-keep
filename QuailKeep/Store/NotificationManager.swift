//
//  NotificationManager.swift
//  QuailKeep
//
//  Real UNUserNotificationCenter scheduling for egg collection, feed phase change,
//  hatch day and overcrowding alerts.
//

import Foundation
import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    @Published var authorized = false

    private let center = UNUserNotificationCenter.current()

    // Stable identifiers so toggles cleanly add/remove.
    private enum ID {
        static let egg = "qk.egg.daily"
        static func feed(_ id: UUID) -> String { "qk.feed.\(id.uuidString)" }
        static func hatch(_ id: UUID) -> String { "qk.hatch.\(id.uuidString)" }
        static func density(_ id: UUID) -> String { "qk.density.\(id.uuidString)" }
    }

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    func refreshAuthStatus() {
        center.getNotificationSettings { s in
            DispatchQueue.main.async {
                self.authorized = (s.authorizationStatus == .authorized || s.authorizationStatus == .provisional)
            }
        }
    }

    private func add(id: String, title: String, body: String, trigger: UNNotificationTrigger) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(req, withCompletionHandler: nil)
    }

    func cancel(_ id: String) { center.removePendingNotificationRequests(withIdentifiers: [id]) }

    // MARK: Egg collection — daily at chosen hour
    func scheduleEggReminder(hour: Int) {
        cancel(ID.egg)
        var comps = DateComponents(); comps.hour = hour; comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        add(id: ID.egg, title: "Collect quail eggs 🥚",
            body: "Time for today's egg collection — daily pickup keeps eggs clean and fresh.",
            trigger: trigger)
    }
    func cancelEggReminder() { cancel(ID.egg) }

    // MARK: Feed phase change — fire at the date a covey crosses into the next phase
    func scheduleFeedChange(for covey: Covey) {
        let id = ID.feed(covey.id)
        cancel(id)
        // Next phase boundary: starter→grower at day 14, grower→layer at maturity.
        let age = CycleEngine.ageDays(covey)
        let boundaryDay: Int = age < 14 ? 14 : covey.line.preset.maturityDays
        guard age < boundaryDay else { return }
        guard let fire = Calendar.current.date(byAdding: .day, value: boundaryDay, to: covey.hatchDate),
              fire > Date() else { return }
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        add(id: id, title: "Switch feed for \(covey.name)",
            body: "\(covey.name) reaches a new growth phase — step the feed to the right protein level.",
            trigger: trigger)
    }

    // MARK: Hatch day — fire on incubation hatch date
    func scheduleHatch(for batch: IncubationBatch) {
        let id = ID.hatch(batch.id)
        cancel(id)
        guard batch.status == .active, batch.hatchDate > Date() else { return }
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: batch.hatchDate)
        comps.hour = 8
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        add(id: id, title: "Hatch day for \(batch.name) 🐣",
            body: "Day \(batch.totalDays) — your quail eggs are due to hatch. Keep the incubator closed and humid.",
            trigger: trigger)
    }
    func cancelHatch(_ id: UUID) { cancel(ID.hatch(id)) }

    // MARK: Density alert — fire soon when a covey is overcrowded
    func scheduleDensityAlert(for covey: Covey) {
        let id = ID.density(covey.id)
        cancel(id)
        let result = DensityEngine.evaluate(covey)
        guard result.status == .risk else { return }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)
        add(id: id, title: "Overcrowding: \(covey.name)",
            body: "\(covey.name) is over the quail density limit — split the covey to avoid pecking and heat stress.",
            trigger: trigger)
    }
    func cancelDensityAlert(_ id: UUID) { cancel(ID.density(id)) }

    func cancelAll() { center.removeAllPendingNotificationRequests() }
}
