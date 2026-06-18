//
//  AppSettings.swift
//  QuailKeep
//
//  App-wide preferences. Backed by UserDefaults with manual objectWillChange so the
//  whole app reacts (plain @AppStorage inside an ObservableObject does NOT publish).
//

import SwiftUI
import Combine

final class AppSettings: ObservableObject {
    private let d = UserDefaults.standard

    // MARK: keys
    private enum K {
        static let theme = "qk_theme"
        static let currency = "qk_currency"
        static let feedPrice = "qk_feedPrice"
        static let currentProtein = "qk_currentProtein"
        static let defaultLine = "qk_defaultLine"
        static let defaultPurpose = "qk_defaultPurpose"
        static let defaultSetup = "qk_defaultSetup"
        static let eggReminderOn = "qk_eggReminderOn"
        static let eggReminderHour = "qk_eggReminderHour"
        static let feedReminderOn = "qk_feedReminderOn"
        static let hatchReminderOn = "qk_hatchReminderOn"
        static let densityReminderOn = "qk_densityReminderOn"
        static let onboarded = "hasCompletedOnboarding"
    }

    // MARK: theme
    var themeMode: ThemeMode {
        get { ThemeMode(rawValue: d.string(forKey: K.theme) ?? "system") ?? .system }
        set { objectWillChange.send(); d.set(newValue.rawValue, forKey: K.theme) }
    }

    // MARK: currency
    var currency: String {
        get { d.string(forKey: K.currency) ?? "$" }
        set { objectWillChange.send(); d.set(newValue, forKey: K.currency) }
    }

    // MARK: cost
    var feedPricePerKg: Double {
        get { d.object(forKey: K.feedPrice) == nil ? 1.2 : d.double(forKey: K.feedPrice) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.feedPrice) }
    }

    // MARK: feed protein the keeper is actually feeding
    var currentFeedProtein: Int {
        get { d.object(forKey: K.currentProtein) == nil ? 24 : d.integer(forKey: K.currentProtein) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.currentProtein) }
    }

    // MARK: defaults seeded from onboarding (prefill Add Covey)
    var defaultLine: QuailLine {
        get { QuailLine(rawValue: d.string(forKey: K.defaultLine) ?? "coturnix") ?? .coturnix }
        set { objectWillChange.send(); d.set(newValue.rawValue, forKey: K.defaultLine) }
    }
    var defaultPurpose: QuailPurpose {
        get { QuailPurpose(rawValue: d.string(forKey: K.defaultPurpose) ?? "eggs") ?? .eggs }
        set { objectWillChange.send(); d.set(newValue.rawValue, forKey: K.defaultPurpose) }
    }
    var defaultSetup: SetupType {
        get { SetupType(rawValue: d.string(forKey: K.defaultSetup) ?? "cage") ?? .cage }
        set { objectWillChange.send(); d.set(newValue.rawValue, forKey: K.defaultSetup) }
    }

    // MARK: reminders
    var eggReminderOn: Bool {
        get { d.bool(forKey: K.eggReminderOn) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.eggReminderOn) }
    }
    var eggReminderHour: Int {
        get { d.object(forKey: K.eggReminderHour) == nil ? 18 : d.integer(forKey: K.eggReminderHour) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.eggReminderHour) }
    }
    var feedReminderOn: Bool {
        get { d.bool(forKey: K.feedReminderOn) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.feedReminderOn) }
    }
    var hatchReminderOn: Bool {
        get { d.bool(forKey: K.hatchReminderOn) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.hatchReminderOn) }
    }
    var densityReminderOn: Bool {
        get { d.bool(forKey: K.densityReminderOn) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.densityReminderOn) }
    }

    // MARK: onboarding flag
    var hasCompletedOnboarding: Bool {
        get { d.bool(forKey: K.onboarded) }
        set { objectWillChange.send(); d.set(newValue, forKey: K.onboarded) }
    }

    func money(_ value: Double) -> String {
        String(format: "\(currency)%.2f", value)
    }
}
