//
//  EggLayView.swift
//  QuailKeep
//
//  Egg collection — today's count, lay % vs the high quail target, 7-day trend.
//

import SwiftUI

struct EggLayView: View {
    @EnvironmentObject var store: QuailStore
    @State private var selected: UUID?

    private var layingCoveys: [Covey] { store.coveys.filter { $0.purpose != .meat } }
    private var covey: Covey? { store.coveys.first { $0.id == selected } ?? layingCoveys.first }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if layingCoveys.isEmpty {
                        QKCard { QKEmptyState(icon: "oval", title: "No laying coveys",
                                              message: "Add an egg or mixed covey to track lay rate.") }
                    } else {
                        picker
                        if let c = covey {
                            counterCard(c)
                            trendCard(c)
                            if let advisory = LayEngine.evaluate(eggsToday: store.eggsToday(c.id), count: c.count, line: c.line).advisory {
                                advisoryCard(advisory)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Egg Lay")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if selected == nil { selected = layingCoveys.first?.id } }
    }

    private var picker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(layingCoveys) { c in
                    QKChip(title: c.name, selected: (selected ?? layingCoveys.first?.id) == c.id) { selected = c.id }
                }
            }
        }
    }

    private func counterCard(_ c: Covey) -> some View {
        let eggs = store.eggsToday(c.id)
        let lay = LayEngine.evaluate(eggsToday: eggs, count: c.count, line: c.line)
        let expected = LayEngine.expectedDaily(count: c.count, line: c.line)
        return QKCard {
            VStack(spacing: 14) {
                HStack(spacing: 18) {
                    QKRing(progress: lay.rate, size: 110, lineWidth: 12, tint: lay.status.color,
                           centerTop: "\(Int(lay.rate*100))%", centerBottom: "lay")
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Today").font(.system(size: 13)).foregroundColor(QK.textSecond)
                        Text("\(eggs) eggs").font(.system(size: 26, weight: .heavy)).foregroundColor(QK.textMain)
                        Text("Target ≈ \(expected)").font(.system(size: 13)).foregroundColor(QK.textSecond)
                        QKStatusPill(text: lay.status.title, color: lay.status.color)
                    }
                    Spacer()
                }
                HStack(spacing: 14) {
                    stepButton("minus") { adjust(c, -1) }
                    Text("\(eggs)").font(.system(size: 30, weight: .bold)).foregroundColor(QK.primary).frame(minWidth: 60)
                    stepButton("plus") { adjust(c, 1) }
                }
            }
        }
        .qkAppear()
    }

    private func trendCard(_ c: Covey) -> some View {
        let logs = Array(store.eggLogs(for: c.id).prefix(7).reversed())
        let maxV = max(Double(logs.map { $0.count }.max() ?? 1), Double(LayEngine.expectedDaily(count: c.count, line: c.line)), 1)
        let df = DateFormatter(); df.dateFormat = "E"
        return QKCard {
            VStack(alignment: .leading, spacing: 12) {
                QKSectionHeader(title: "7-day trend", icon: "chart.bar.fill")
                if logs.isEmpty {
                    Text("No collections logged yet.").font(.system(size: 13)).foregroundColor(QK.textSecond)
                } else {
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(logs) { log in
                            VStack(spacing: 4) {
                                Text("\(log.count)").font(.system(size: 10, weight: .bold)).foregroundColor(QK.textSecond)
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(QK.primary)
                                    .frame(height: max(6, CGFloat(Double(log.count) / maxV) * 90))
                                Text(df.string(from: log.date)).font(.system(size: 10)).foregroundColor(QK.textMuted)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 130)
                }
            }
        }
    }

    private func advisoryCard(_ text: String) -> some View {
        QKCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundColor(QK.danger)
                Text(text).font(.system(size: 13)).foregroundColor(QK.textMain)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(QK.onPrimary)
                .frame(width: 50, height: 50).background(QK.primary).clipShape(Circle())
        }.buttonStyle(QKPressStyle())
    }

    private func adjust(_ c: Covey, _ delta: Int) {
        let n = max(0, store.eggsToday(c.id) + delta)
        store.logEggs(coveyID: c.id, count: n)
    }
}
