//
//  DensityWelfareView.swift
//  QuailKeep
//
//  Stocking density vs the quail limit + cannibalism / crowding risk.
//

import SwiftUI

struct DensityWelfareView: View {
    @EnvironmentObject var store: QuailStore
    @State private var selected: UUID?

    private var covey: Covey? { store.coveys.first { $0.id == selected } ?? store.coveys.first }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if store.coveys.isEmpty {
                        QKCard { QKEmptyState(icon: "square.grid.3x3", title: "No coveys", message: "Add a covey to check density.") }
                    } else {
                        picker
                        if let c = covey {
                            let res = DensityEngine.evaluate(c)
                            gaugeCard(c, res)
                            statsCard(c, res)
                            advisoryCard(res)
                            riskCard
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Density & Welfare")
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

    private func gaugeCard(_ c: Covey, _ res: DensityResult) -> some View {
        let ratio = res.recommended > 0 ? min(1.5, res.cm2PerBird / res.recommended) : 1
        return QKCard {
            VStack(spacing: 12) {
                QKRing(progress: min(1, ratio), size: 130, lineWidth: 14, tint: res.status.color,
                       centerTop: "\(Int(res.cm2PerBird))", centerBottom: "cm²/bird")
                QKStatusPill(text: res.status.title, color: res.status.color)
                Text("Recommended ≥ \(Int(res.recommended)) cm²/bird in \(c.setup.title.lowercased())")
                    .font(.system(size: 12)).foregroundColor(QK.textSecond)
            }.frame(maxWidth: .infinity)
        }
        .qkAppear()
    }

    private func statsCard(_ c: Covey, _ res: DensityResult) -> some View {
        QKCard {
            HStack(spacing: 12) {
                QKStat(value: "\(c.count)", label: "birds now", color: QK.quailBrown, icon: "circle.grid.2x2.fill")
                QKStat(value: "\(res.maxBirds)", label: "max here", color: QK.olive, icon: "checkmark.circle.fill")
                QKStat(value: res.overBy > 0 ? "+\(res.overBy)" : "0", label: "over limit",
                       color: res.overBy > 0 ? QK.danger : QK.statusOK, icon: "exclamationmark.triangle.fill")
            }
        }
    }

    private func advisoryCard(_ res: DensityResult) -> some View {
        QKCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: res.status == .normal ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(res.status.color)
                Text(res.advisory).font(.system(size: 13)).foregroundColor(QK.textMain)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var riskCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Crowding risks", icon: "eye.trianglebadge.exclamationmark.fill")
                bullet("Cannibalism & feather pecking spread fast in crowded quail.")
                bullet("Heat builds up — stuffy cages raise heat-stress risk.")
                bullet("Lay rate and growth both drop under stress.")
                bullet("Fix: add space, reduce numbers, dim the light, add cover.")
            }
        }
    }

    private func bullet(_ t: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(QK.primary).frame(width: 6, height: 6).padding(.top, 6)
            Text(t).font(.system(size: 13)).foregroundColor(QK.textSecond)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
