//
//  SettingsView.swift
//  QuailKeep
//
//  Theme, currency, cost, reminders, line presets, backup and reset — all wired.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifier: NotificationManager

    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var showReset = false

    private let currencies = ["$", "€", "£", "₽", "¥", "₴"]

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        themeCard
                        currencyCard
                        costCard
                        remindersLink
                        presetsCard
                        dataCard
                        aboutCard
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 96)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        .alert(isPresented: $showReset) {
            Alert(title: Text("Reset all data?"),
                  message: Text("This deletes every covey, log, batch, sale and photo. This cannot be undone."),
                  primaryButton: .destructive(Text("Reset")) { store.wipeAll() },
                  secondaryButton: .cancel())
        }
    }

    // MARK: Theme

    private var themeCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                QKSectionHeader(title: "Appearance", icon: "paintbrush.fill")
                HStack(spacing: 8) {
                    ForEach(ThemeMode.allCases) { mode in
                        QKChip(title: mode.title, icon: icon(mode), selected: settings.themeMode == mode) {
                            settings.themeMode = mode
                        }
                    }
                }
            }
        }
        .qkAppear()
    }

    private func icon(_ m: ThemeMode) -> String {
        switch m { case .system: return "circle.lefthalf.filled"; case .light: return "sun.max.fill"; case .dark: return "moon.fill" }
    }

    // MARK: Currency

    private var currencyCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                QKSectionHeader(title: "Currency", icon: "coloncurrencysign.circle.fill")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(currencies, id: \.self) { c in
                            QKChip(title: c, selected: settings.currency == c) { settings.currency = c }
                        }
                    }
                }
            }
        }
    }

    // MARK: Cost / protein

    private var costCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 14) {
                QKSectionHeader(title: "Feed & protein", icon: "leaf.fill")
                HStack {
                    Text("Feed price (\(settings.currency)/kg)").font(.system(size: 14)).foregroundColor(QK.textMain)
                    Spacer()
                    Stepper(value: Binding(get: { settings.feedPricePerKg }, set: { settings.feedPricePerKg = $0 }),
                            in: 0...50, step: 0.1) {
                        Text(String(format: "%.1f", settings.feedPricePerKg))
                            .font(.system(size: 16, weight: .bold)).foregroundColor(QK.primaryActive)
                    }
                }
                Divider().background(QK.divider)
                HStack {
                    Text("Current feed protein").font(.system(size: 14)).foregroundColor(QK.textMain)
                    Spacer()
                    Stepper(value: Binding(get: { settings.currentFeedProtein }, set: { settings.currentFeedProtein = $0 }),
                            in: 10...32) {
                        Text("\(settings.currentFeedProtein)%")
                            .font(.system(size: 16, weight: .bold)).foregroundColor(QK.primaryActive)
                    }
                }
            }
        }
    }

    // MARK: Reminders link

    private var remindersLink: some View {
        NavigationLink(destination: RemindersView()) {
            HStack(spacing: 10) {
                Image(systemName: "bell.fill").foregroundColor(QK.primary).frame(width: 24)
                Text("Reminders").font(.system(size: 15, weight: .semibold)).foregroundColor(QK.textMain)
                Spacer()
                Image(systemName: notifier.authorized ? "checkmark.circle.fill" : "chevron.right")
                    .font(.system(size: 13)).foregroundColor(notifier.authorized ? QK.statusOK : QK.textMuted)
            }
            .padding(16).background(QK.card).cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(QK.border, lineWidth: 1))
        }
        .buttonStyle(QKPressStyle())
    }

    // MARK: Line presets reference

    private var presetsCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Line presets", subtitle: "Quail biology reference", icon: "list.bullet.rectangle.fill")
                ForEach(QuailLine.allCases) { l in
                    let p = l.preset
                    VStack(alignment: .leading, spacing: 2) {
                        Text(l.longTitle).font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                        Text("Mature \(p.maturityDays)d · lay \(Int(p.targetLayRate*100))% · \(Int(p.adultWeightG))g · incubate \(p.incubationDays)d · \(p.layerProtein)% layer protein")
                            .font(.system(size: 11)).foregroundColor(QK.textSecond)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if l != QuailLine.allCases.last { Divider().background(QK.divider) }
                }
            }
        }
    }

    // MARK: Backup / reset

    private var dataCard: some View {
        QKCard {
            VStack(spacing: 12) {
                QKSectionHeader(title: "Data", icon: "externaldrive.fill")
                QKButton(title: "Backup / Export JSON", icon: "square.and.arrow.up", kind: .secondary) {
                    if let url = exportBackup() { shareItems = [url]; showShare = true }
                }
                QKButton(title: "Reset All Data", icon: "trash", kind: .danger) { showReset = true }
            }
        }
    }

    private var aboutCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("Quail Keep").font(.system(size: 16, weight: .heavy, design: .rounded)).foregroundColor(QK.textMain)
                Text("Small birds, fast results.").font(.system(size: 13)).foregroundColor(QK.textSecond)
                Text("A specialised quail manager — every cycle, lay, feed and incubation norm is tuned to quail biology, not chickens. Estimates support your judgement; they don't replace a vet.")
                    .font(.system(size: 12)).foregroundColor(QK.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Text("v1.0 · all data stored locally on this device").font(.system(size: 11)).foregroundColor(QK.textMuted)
            }
        }
    }

    // MARK: Backup encoding

    private struct QKBackup: Codable {
        var coveys: [Covey]; var eggLogs: [EggLog]; var weightLogs: [WeightLog]
        var batches: [IncubationBatch]; var sales: [SaleRecord]; var checks: [DailyCheck]
        var history: [HistoryEvent]
    }

    private func exportBackup() -> URL? {
        let backup = QKBackup(coveys: store.coveys, eggLogs: store.eggLogs, weightLogs: store.weightLogs,
                              batches: store.batches, sales: store.sales, checks: store.checks, history: store.history)
        let encoder = JSONEncoder(); encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(backup) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("QuailKeep-Backup.json")
        do { try data.write(to: url); return url } catch { return nil }
    }
}
