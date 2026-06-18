//
//  FastCycleView.swift
//  QuailKeep
//
//  Accelerated quail cycle timeline (weeks, not months) with current stage & advice.
//

import SwiftUI

struct FastCycleView: View {
    @EnvironmentObject var store: QuailStore
    @State private var selected: UUID?

    private var covey: Covey? {
        store.coveys.first { $0.id == selected } ?? store.coveys.first
    }

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        if store.coveys.isEmpty {
                            QKCard { QKEmptyState(icon: "arrow.triangle.2.circlepath", title: "No coveys",
                                                  message: "Add a covey to see its accelerated cycle.") }
                        } else {
                            coveyPicker
                            if let c = covey {
                                headerCard(c)
                                timeline(c)
                                adviceCard(c)
                                linksCard
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 96)
                }
            }
            .navigationTitle("Fast Cycle")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var coveyPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.coveys) { c in
                    QKChip(title: c.name, selected: (selected ?? store.coveys.first?.id) == c.id) {
                        selected = c.id
                    }
                }
            }
        }
    }

    private func headerCard(_ c: Covey) -> some View {
        let stage = CycleEngine.stage(c)
        let toLay = CycleEngine.daysToPointOfLay(c)
        return QKCard {
            HStack(spacing: 16) {
                QKRing(progress: CycleEngine.progressToMaturity(c), size: 100, lineWidth: 11,
                       tint: stage.color,
                       centerTop: "wk \(Int(CycleEngine.ageWeeks(c)))",
                       centerBottom: "age")
                VStack(alignment: .leading, spacing: 8) {
                    QKStatusPill(text: stage.title, color: stage.color)
                    Text("\(CycleEngine.ageDays(c)) days old").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                    if c.purpose == .meat {
                        Text("Meat line — finishing toward \(Int(c.line.preset.carcassWeightG)) g carcass")
                            .font(.system(size: 12)).foregroundColor(QK.textSecond)
                    } else if toLay > 0 {
                        Text("Point of lay in \(toLay) days").font(.system(size: 13, weight: .bold)).foregroundColor(QK.primaryActive)
                    } else {
                        Text("In lay — collect daily").font(.system(size: 13, weight: .bold)).foregroundColor(QK.statusOK)
                    }
                }
                Spacer()
            }
        }
        .qkAppear()
    }

    private func timeline(_ c: Covey) -> some View {
        let current = CycleEngine.stage(c)
        let stages = stagePlan(for: c)
        return VStack(alignment: .leading, spacing: 0) {
            QKSectionHeader(title: "Cycle timeline", subtitle: "Weeks, not months", icon: "calendar")
                .padding(.bottom, 8)
            ForEach(0..<stages.count, id: \.self) { i in
                let s = stages[i]
                let isCurrent = s.stage == current
                let isPast = stageIndex(current, in: stages) > i
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 0) {
                        ZStack {
                            Circle().fill(isCurrent ? s.stage.color : (isPast ? s.stage.color.opacity(0.5) : QK.bgDepth))
                                .frame(width: 30, height: 30)
                            Image(systemName: s.stage.icon).font(.system(size: 13))
                                .foregroundColor(isCurrent || isPast ? .white : QK.textMuted)
                        }
                        if i < stages.count - 1 {
                            Rectangle().fill(isPast ? s.stage.color.opacity(0.5) : QK.border)
                                .frame(width: 3, height: 40)
                        }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(s.stage.title).font(.system(size: 15, weight: .bold))
                                .foregroundColor(isCurrent ? s.stage.color : QK.textMain)
                            if isCurrent { QKStatusPill(text: "now", color: s.stage.color) }
                        }
                        Text(s.weeks).font(.system(size: 12, weight: .semibold)).foregroundColor(QK.textSecond)
                        Text(s.stage.advice).font(.system(size: 12)).foregroundColor(QK.textSecond)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                }
            }
        }
        .padding(16)
        .background(QK.card).cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(QK.border, lineWidth: 1))
    }

    private func adviceCard(_ c: Covey) -> some View {
        QKCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "lightbulb.fill").foregroundColor(QK.warn)
                VStack(alignment: .leading, spacing: 4) {
                    Text("What to do now").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                    Text(CycleEngine.stage(c).advice).font(.system(size: 13)).foregroundColor(QK.textSecond)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var linksCard: some View {
        HStack(spacing: 12) {
            NavigationLink(destination: EggLayView()) {
                miniLink("Egg Lay", "oval.fill", QK.statusOK)
            }.buttonStyle(QKPressStyle())
            NavigationLink(destination: WeightMeatView()) {
                miniLink("Weight", "scalemass.fill", QK.quailBrown)
            }.buttonStyle(QKPressStyle())
        }
    }

    private func miniLink(_ t: String, _ icon: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(color)
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(QK.textMuted)
        }
        .padding(14).frame(maxWidth: .infinity)
        .background(QK.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(QK.border, lineWidth: 1))
    }

    // MARK: stage plan

    private struct StagePlan { let stage: CycleStage; let weeks: String }

    private func stagePlan(for c: Covey) -> [StagePlan] {
        let mW = max(4, c.line.preset.maturityDays / 7)
        let last: CycleStage = c.purpose == .meat ? .finishing : .laying
        return [
            StagePlan(stage: .brooding, weeks: "Week 0–2"),
            StagePlan(stage: .growing, weeks: "Week 2–\(mW - 1)"),
            StagePlan(stage: .maturing, weeks: "Week \(mW - 1)–\(mW)"),
            StagePlan(stage: last, weeks: "Week \(mW)+")
        ]
    }

    private func stageIndex(_ stage: CycleStage, in plan: [StagePlan]) -> Int {
        plan.firstIndex { $0.stage == stage } ?? 0
    }
}
