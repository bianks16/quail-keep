//
//  HighProteinFeedView.swift
//  QuailKeep
//
//  Quail feed: phase by age, high protein target, consumption, low-protein warning.
//

import SwiftUI

struct HighProteinFeedView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @State private var selected: UUID?

    private var covey: Covey? { store.coveys.first { $0.id == selected } ?? store.coveys.first }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if store.coveys.isEmpty {
                        QKCard { QKEmptyState(icon: "leaf", title: "No coveys", message: "Add a covey to plan feed.") }
                    } else {
                        picker
                        if let c = covey {
                            let res = FeedEngine.evaluate(c, currentProtein: settings.currentFeedProtein)
                            phaseCard(c, res)
                            proteinCard(c, res)
                            consumptionCard(res)
                            phaseReference(c)
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("High-Protein Feed")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if selected == nil { selected = store.coveys.first?.id } }
    }

    private var picker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.coveys) { c in
                    QKChip(title: c.name, selected: (selected ?? store.coveys.first?.id) == c.id) { selected = c.id }
                }
            }
        }
    }

    private func phaseCard(_ c: Covey, _ res: FeedResult) -> some View {
        QKCard {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(res.phase.color.opacity(0.18)).frame(width: 56, height: 56)
                    Image(systemName: "leaf.fill").foregroundColor(res.phase.color)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(res.phase.title) feed").font(.system(size: 18, weight: .bold)).foregroundColor(QK.textMain)
                    Text("Age \(CycleEngine.ageDays(c)) days").font(.system(size: 12)).foregroundColor(QK.textSecond)
                }
                Spacer()
                VStack(spacing: 2) {
                    Text("\(res.proteinTarget)%").font(.system(size: 24, weight: .heavy)).foregroundColor(res.phase.color)
                    Text("protein").font(.system(size: 11)).foregroundColor(QK.textSecond)
                }
            }
        }
        .qkAppear()
    }

    private func proteinCard(_ c: Covey, _ res: FeedResult) -> some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Your current feed protein").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                HStack {
                    Text("\(settings.currentFeedProtein)%").font(.system(size: 28, weight: .heavy))
                        .foregroundColor(settings.currentFeedProtein < res.proteinTarget - 1 ? QK.danger : QK.statusOK)
                    Spacer()
                    Stepper("", value: Binding(get: { settings.currentFeedProtein },
                                               set: { settings.currentFeedProtein = $0 }),
                            in: 10...32).labelsHidden()
                }
                if let warning = res.warning {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(QK.danger)
                        Text(warning).font(.system(size: 12)).foregroundColor(QK.textMain)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10).background(QK.danger.opacity(0.10)).cornerRadius(10)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(QK.statusOK)
                        Text("Protein meets the \(res.proteinTarget)% \(res.phase.title) target.")
                            .font(.system(size: 12)).foregroundColor(QK.textSecond)
                    }
                }
            }
        }
    }

    private func consumptionCard(_ res: FeedResult) -> some View {
        QKCard {
            VStack(spacing: 12) {
                QKSectionHeader(title: "Consumption", icon: "scalemass")
                HStack(spacing: 12) {
                    QKStat(value: String(format: "%.2f", res.dailyKg), label: "kg / day", color: QK.olive, icon: "sun.max.fill")
                    QKStat(value: String(format: "%.1f", res.weeklyKg), label: "kg / week", color: QK.primary, icon: "calendar")
                }
            }
        }
    }

    private func phaseReference(_ c: Covey) -> some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Quail feed plan", subtitle: "Protein runs higher than chicken", icon: "list.bullet")
                refRow("Starter", "0–2 wk", c.line.preset.starterProtein)
                Divider().background(QK.divider)
                refRow("Grower", "2 wk–point of lay", c.line.preset.growerProtein)
                Divider().background(QK.divider)
                refRow("Layer", "Point of lay onward + calcium", c.line.preset.layerProtein)
            }
        }
    }

    private func refRow(_ name: String, _ when: String, _ protein: Int) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                Text(when).font(.system(size: 11)).foregroundColor(QK.textSecond)
            }
            Spacer()
            Text("\(protein)% protein").font(.system(size: 14, weight: .bold)).foregroundColor(QK.primaryActive)
        }
    }
}
