//
//  WeightMeatView.swift
//  QuailKeep
//
//  Weight gain for meat / Jumbo lines: progress to target, ADG, est. slaughter date.
//

import SwiftUI

struct WeightMeatView: View {
    @EnvironmentObject var store: QuailStore
    @State private var selected: UUID?
    @State private var newWeight = ""

    private var covey: Covey? { store.coveys.first { $0.id == selected } ?? store.coveys.first }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if store.coveys.isEmpty {
                        QKCard { QKEmptyState(icon: "scalemass", title: "No coveys", message: "Add a covey to track weight.") }
                    } else {
                        picker
                        if let c = covey {
                            let res = WeightEngine.evaluate(c, logs: store.weightLogs(for: c.id))
                            progressCard(c, res)
                            logCard(c)
                            statsCard(c, res)
                            historyCard(c)
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Weight & Meat")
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

    private func progressCard(_ c: Covey, _ res: WeightResult) -> some View {
        QKCard {
            HStack(spacing: 16) {
                QKRing(progress: res.progress, size: 110, lineWidth: 12, tint: QK.quailBrown,
                       centerTop: "\(Int(res.current)) g", centerBottom: "of \(Int(res.target)) g")
                VStack(alignment: .leading, spacing: 8) {
                    if res.isMeatLine {
                        Text("Target carcass").font(.system(size: 12)).foregroundColor(QK.textSecond)
                        Text("\(Int(c.line.preset.carcassWeightG)) g").font(.system(size: 22, weight: .bold)).foregroundColor(QK.textMain)
                    } else {
                        Text("Adult target").font(.system(size: 12)).foregroundColor(QK.textSecond)
                        Text("\(Int(res.target)) g").font(.system(size: 22, weight: .bold)).foregroundColor(QK.textMain)
                    }
                    if res.daysToTarget > 0 {
                        QKStatusPill(text: "~\(res.daysToTarget) d to target", color: QK.primary)
                    } else {
                        QKStatusPill(text: "Target reached", color: QK.statusOK)
                    }
                }
                Spacer()
            }
        }
        .qkAppear()
    }

    private func logCard(_ c: Covey) -> some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Log average weight").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                HStack(spacing: 10) {
                    TextField("grams", text: $newWeight)
                        .keyboardType(.numberPad)
                        .padding(12).background(QK.bgSecondary).cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(QK.border, lineWidth: 1))
                    QKButton(title: "Save", icon: "plus", kind: .primary, fullWidth: false) {
                        if let g = Double(newWeight), g > 0 {
                            store.logWeight(coveyID: c.id, grams: g)
                            newWeight = ""
                        }
                    }
                }
            }
        }
    }

    private func statsCard(_ c: Covey, _ res: WeightResult) -> some View {
        QKCard {
            HStack(spacing: 12) {
                QKStat(value: String(format: "%.1f", res.adgGrams), label: "g / day gain", color: QK.olive, icon: "arrow.up.right")
                QKStat(value: "\(Int(res.current))", label: "current g", color: QK.quailBrown, icon: "scalemass.fill")
                QKStat(value: "\(Int(res.progress*100))%", label: "to target", color: QK.primary, icon: "target")
            }
        }
    }

    private func historyCard(_ c: Covey) -> some View {
        let logs = store.weightLogs(for: c.id).reversed()
        let df = DateFormatter(); df.dateStyle = .medium
        return QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Weight history", icon: "clock")
                if store.weightLogs(for: c.id).isEmpty {
                    Text("No weigh-ins logged yet.").font(.system(size: 13)).foregroundColor(QK.textSecond)
                } else {
                    ForEach(Array(logs)) { log in
                        HStack {
                            Text(df.string(from: log.date)).font(.system(size: 13)).foregroundColor(QK.textSecond)
                            Spacer()
                            Text("\(Int(log.avgGrams)) g").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                        }
                        Divider().background(QK.divider)
                    }
                }
            }
        }
    }
}
