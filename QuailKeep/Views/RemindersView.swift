//
//  RemindersView.swift
//  QuailKeep
//
//  Real UNUserNotificationCenter reminders, wired to the store's data.
//

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifier: NotificationManager

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    authCard
                    eggCard
                    toggleCard("Feed change", "Alert when a covey reaches a new growth phase and needs different feed.",
                               "leaf.fill", QK.olive, isOn: settings.feedReminderOn) { on in
                        settings.feedReminderOn = on
                        if on { store.coveys.forEach { notifier.scheduleFeedChange(for: $0) } }
                        else { store.coveys.forEach { NotificationManager.shared.cancel("qk.feed.\($0.id.uuidString)") } }
                    }
                    toggleCard("Hatch day", "Reminder on each active batch's hatch date (16–18 days).",
                               "timer", QK.primary, isOn: settings.hatchReminderOn) { on in
                        settings.hatchReminderOn = on
                        if on { store.batches.forEach { notifier.scheduleHatch(for: $0) } }
                        else { store.batches.forEach { notifier.cancelHatch($0.id) } }
                    }
                    toggleCard("Overcrowding", "Alert when a covey goes over the quail density limit.",
                               "exclamationmark.triangle.fill", QK.danger, isOn: settings.densityReminderOn) { on in
                        settings.densityReminderOn = on
                        if on { store.coveys.forEach { notifier.scheduleDensityAlert(for: $0) } }
                        else { store.coveys.forEach { notifier.cancelDensityAlert($0.id) } }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { notifier.refreshAuthStatus() }
    }

    private var authCard: some View {
        QKCard {
            HStack(spacing: 12) {
                Image(systemName: notifier.authorized ? "bell.badge.fill" : "bell.slash.fill")
                    .foregroundColor(notifier.authorized ? QK.statusOK : QK.textMuted).font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text(notifier.authorized ? "Notifications on" : "Notifications off")
                        .font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                    Text(notifier.authorized ? "QuailKeep can send reminders." : "Enable to receive reminders.")
                        .font(.system(size: 12)).foregroundColor(QK.textSecond)
                }
                Spacer()
                if !notifier.authorized {
                    QKButton(title: "Enable", kind: .primary, fullWidth: false) {
                        notifier.requestAuthorization()
                    }
                }
            }
        }
        .qkAppear()
    }

    private var eggCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "oval.fill").foregroundColor(QK.statusOK).frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Collect eggs").font(.system(size: 15, weight: .bold)).foregroundColor(QK.textMain)
                        Text("Daily reminder to collect.").font(.system(size: 12)).foregroundColor(QK.textSecond)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(get: { settings.eggReminderOn }, set: { on in
                        settings.eggReminderOn = on
                        if on { notifier.requestAuthorization(); notifier.scheduleEggReminder(hour: settings.eggReminderHour) }
                        else { notifier.cancelEggReminder() }
                    })).labelsHidden().toggleStyle(SwitchToggleStyle(tint: QK.primary))
                }
                if settings.eggReminderOn {
                    Divider().background(QK.divider)
                    HStack {
                        Text("Time").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textSecond)
                        Spacer()
                        Stepper(value: Binding(get: { settings.eggReminderHour }, set: { h in
                            settings.eggReminderHour = h
                            notifier.scheduleEggReminder(hour: h)
                        }), in: 0...23) {
                            Text(String(format: "%02d:00", settings.eggReminderHour))
                                .font(.system(size: 16, weight: .bold)).foregroundColor(QK.primaryActive)
                        }
                    }
                }
            }
        }
    }

    private func toggleCard(_ title: String, _ subtitle: String, _ icon: String, _ color: Color,
                            isOn: Bool, onChange: @escaping (Bool) -> Void) -> some View {
        QKCard {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundColor(color).frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(QK.textMain)
                    Text(subtitle).font(.system(size: 12)).foregroundColor(QK.textSecond)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { isOn }, set: { v in
                    if v { notifier.requestAuthorization() }
                    onChange(v)
                })).labelsHidden().toggleStyle(SwitchToggleStyle(tint: color))
            }
        }
    }
}
