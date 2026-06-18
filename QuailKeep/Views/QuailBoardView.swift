//
//  QuailBoardView.swift
//  QuailKeep
//
//  Main dashboard — summary, coveys, quick actions and the care-tools grid.
//

import SwiftUI

struct QuailBoardView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @State private var showAddCovey = false
    @State private var showLogEggs = false

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        summaryCard
                        quickActions
                        coveysSection
                        toolsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 96)
                }
            }
            .navigationTitle("Quail Board")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showAddCovey) { AddCoveyView() }
        .sheet(isPresented: $showLogEggs) { LogEggsView() }
    }

    // MARK: Summary

    private var summaryCard: some View {
        QKCard {
            VStack(spacing: 14) {
                HStack(spacing: 16) {
                    QKRing(progress: store.overallLayRate(),
                           size: 96, lineWidth: 11, tint: QK.primary,
                           centerTop: "\(Int(store.overallLayRate()*100))%",
                           centerBottom: "lay rate")
                    VStack(alignment: .leading, spacing: 10) {
                        summaryRow("oval.fill", "\(store.eggsTodayTotal())", "eggs today", QK.statusOK)
                        summaryRow("leaf.fill", String(format: "%.2f kg", store.feedTodayKg()), "feed today", QK.olive)
                        summaryRow("circle.grid.2x2.fill", "\(store.totalBirds())", "birds in \(store.coveys.count) coveys", QK.quailBrown)
                    }
                    Spacer()
                }
                if let ev = store.nextEvent() {
                    HStack(spacing: 8) {
                        Image(systemName: "bell.fill").foregroundColor(QK.primary)
                        Text("Next: \(ev.title)").font(.system(size: 13, weight: .semibold)).foregroundColor(QK.textMain)
                        Spacer()
                        Text(relative(ev.date)).font(.system(size: 13, weight: .bold)).foregroundColor(QK.primaryActive)
                    }
                    .padding(10)
                    .background(QK.bgSecondary)
                    .cornerRadius(12)
                }
            }
        }
        .qkAppear()
    }

    private func summaryRow(_ icon: String, _ value: String, _ label: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(color).frame(width: 22)
            Text(value).font(.system(size: 17, weight: .bold)).foregroundColor(QK.textMain)
            Text(label).font(.system(size: 12)).foregroundColor(QK.textSecond)
        }
    }

    // MARK: Quick actions

    private var quickActions: some View {
        HStack(spacing: 12) {
            QKButton(title: "Add Covey", icon: "plus", kind: .primary) { showAddCovey = true }
            QKButton(title: "Log Eggs", icon: "oval.fill", kind: .olive) { showLogEggs = true }
        }
    }

    // MARK: Coveys

    private var coveysSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            QKSectionHeader(title: "Coveys", subtitle: "Tap to open the full card", icon: "square.grid.2x2.fill")
            if store.coveys.isEmpty {
                QKCard { QKEmptyState(icon: "plus.circle", title: "No coveys yet",
                                      message: "Add your first quail covey to start the cycle.") }
            } else {
                ForEach(store.coveys) { covey in
                    NavigationLink(destination: CoveyDetailView(coveyID: covey.id)) {
                        CoveyCard(covey: covey)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    // MARK: Tools grid

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            QKSectionHeader(title: "Care tools", icon: "wrench.and.screwdriver.fill")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                tool("Egg Lay", "oval.fill", QK.statusOK, AnyView(EggLayView()))
                tool("Feed", "leaf.fill", QK.olive, AnyView(HighProteinFeedView()))
                tool("Weight & Meat", "scalemass.fill", QK.quailBrown, AnyView(WeightMeatView()))
                tool("Density", "square.grid.3x3.fill", QK.danger, AnyView(DensityWelfareView()))
                tool("Heat & Air", "thermometer.sun.fill", QK.warn, AnyView(HeatAirView()))
                tool("Sexing & Sound", "waveform", QK.primary, AnyView(SexingSoundView()))
                tool("Sales & Cost", "dollarsign.circle.fill", QK.statusOK, AnyView(SalesCostView()))
                tool("Daily Check", "checkmark.seal.fill", QK.olive, AnyView(DailyCheckView()))
                tool("Photos", "photo.fill", QK.quailBrown, AnyView(MarkerPhotoView()))
                tool("History", "clock.arrow.circlepath", QK.primary, AnyView(HistoryView()))
            }
        }
    }

    private func tool(_ title: String, _ icon: String, _ color: Color, _ dest: AnyView) -> some View {
        NavigationLink(destination: dest) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 18)).foregroundColor(color).frame(width: 26)
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
            }
            .padding(14)
            .background(QK.card)
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(QK.border, lineWidth: 1))
        }
        .buttonStyle(QKPressStyle())
    }

    private func relative(_ date: Date) -> String {
        let days = QKMath.daysBetween(Date(), date)
        if days <= 0 { return "today" }
        if days == 1 { return "tomorrow" }
        return "in \(days) d"
    }
}

// MARK: - Covey card

struct CoveyCard: View {
    @EnvironmentObject var store: QuailStore
    let covey: Covey

    var body: some View {
        let stage = CycleEngine.stage(covey)
        let eggs = store.eggsToday(covey.id)
        let lay = LayEngine.evaluate(eggsToday: eggs, count: covey.count, line: covey.line)
        return QKCard {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(stage.color.opacity(0.18)).frame(width: 50, height: 50)
                    Image(systemName: stage.icon).foregroundColor(stage.color)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(covey.name).font(.system(size: 16, weight: .bold)).foregroundColor(QK.textMain)
                    Text("\(covey.count) × \(covey.line.title) · wk \(Int(CycleEngine.ageWeeks(covey)))")
                        .font(.system(size: 12)).foregroundColor(QK.textSecond)
                    HStack(spacing: 6) {
                        QKStatusPill(text: stage.title, color: stage.color)
                        if covey.purpose != .meat {
                            QKStatusPill(text: "\(eggs) eggs", color: lay.status.color)
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(QK.textMuted)
            }
        }
    }
}
