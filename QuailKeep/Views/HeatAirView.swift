//
//  HeatAirView.swift
//  QuailKeep
//
//  Heat sensitivity: brooder temp curve by age, ventilation, overheat warnings.
//

import SwiftUI

struct HeatAirView: View {
    @EnvironmentObject var store: QuailStore
    @State private var selected: UUID?

    private var covey: Covey? { store.coveys.first { $0.id == selected } ?? store.coveys.first }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if store.coveys.isEmpty {
                        QKCard { QKEmptyState(icon: "thermometer.sun", title: "No coveys", message: "Add a covey to plan temperature.") }
                    } else {
                        picker
                        if let c = covey {
                            let res = HeatEngine.target(c)
                            targetCard(c, res)
                            advisoryCard(res)
                            curveCard(c)
                            tipsCard
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Heat & Air")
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

    private func targetCard(_ c: Covey, _ res: HeatResult) -> some View {
        QKCard {
            HStack(spacing: 16) {
                ZStack {
                    Circle().fill(QK.warn.opacity(0.18)).frame(width: 84, height: 84)
                    VStack(spacing: 0) {
                        Text("\(Int(res.targetC))°").font(.system(size: 30, weight: .heavy)).foregroundColor(QK.warn)
                        Text("C").font(.system(size: 12, weight: .bold)).foregroundColor(QK.warn)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(res.isBrooding ? "Brooding target" : "Adult comfort").font(.system(size: 16, weight: .bold)).foregroundColor(QK.textMain)
                    Text("Week \(Int(CycleEngine.ageWeeks(c)))").font(.system(size: 12)).foregroundColor(QK.textSecond)
                    QKStatusPill(text: res.isBrooding ? "Keep warm" : "Keep cool", color: res.isBrooding ? QK.warn : QK.statusOK)
                }
                Spacer()
            }
        }
        .qkAppear()
    }

    private func advisoryCard(_ res: HeatResult) -> some View {
        QKCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "lightbulb.fill").foregroundColor(QK.warn)
                Text(res.advisory).font(.system(size: 13)).foregroundColor(QK.textMain)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func curveCard(_ c: Covey) -> some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                QKSectionHeader(title: "Brooder temp curve", subtitle: "Drop ~3 °C per week", icon: "chart.line.downtrend.xyaxis")
                let weeks = [0, 1, 2, 3, 4]
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(weeks, id: \.self) { w in
                        let t = max(24, 35 - Double(w) * 3)
                        let isNow = Int(CycleEngine.ageWeeks(c)) == w
                        VStack(spacing: 4) {
                            Text("\(Int(t))°").font(.system(size: 11, weight: .bold)).foregroundColor(isNow ? QK.warn : QK.textSecond)
                            RoundedRectangle(cornerRadius: 5)
                                .fill(isNow ? QK.warn : QK.primary.opacity(0.5))
                                .frame(height: CGFloat((t - 20) * 6))
                            Text("wk \(w)").font(.system(size: 10)).foregroundColor(QK.textMuted)
                        }.frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 120)
            }
        }
    }

    private var tipsCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Air & heat tips", icon: "wind")
                bullet("Ventilate to clear ammonia — but no direct draft on the birds.")
                bullet("Above 30 °C: add shade, cool water, more airflow.")
                bullet("Panting, wings held out = overheating. Act fast.")
                bullet("Chicks pile under the lamp when cold, scatter when too hot.")
            }
        }
    }

    private func bullet(_ t: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(QK.warn).frame(width: 6, height: 6).padding(.top, 6)
            Text(t).font(.system(size: 13)).foregroundColor(QK.textSecond)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
