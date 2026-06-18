//
//  ReportsView.swift
//  QuailKeep
//
//  Flock report: summary metrics, PDF + CSV export, link to history.
//

import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @State private var shareItems: [Any] = []
    @State private var showShare = false

    private var sales: SalesResult {
        SalesEngine.evaluate(sales: store.sales, feedKgUsed: store.feedKgUsedAllTime(),
                             feedPricePerKg: settings.feedPricePerKg, eggsCollected: store.eggsCollectedAllTime())
    }

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        overviewCard
                        productionCard
                        financeCard
                        exportCard
                        NavigationLink(destination: HistoryView()) { historyLink }
                            .buttonStyle(QKPressStyle())
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 96)
                }
            }
            .navigationTitle("Reports")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
    }

    private var overviewCard: some View {
        QKCard {
            VStack(spacing: 12) {
                QKSectionHeader(title: "Overview", icon: "doc.text.fill")
                HStack(spacing: 12) {
                    QKStat(value: "\(store.coveys.count)", label: "coveys", color: QK.primary, icon: "square.grid.2x2.fill")
                    QKStat(value: "\(store.totalBirds())", label: "birds", color: QK.quailBrown, icon: "circle.grid.2x2.fill")
                    QKStat(value: "\(store.batches.filter { $0.status == .active }.count)", label: "incubating", color: QK.olive, icon: "timer")
                }
            }
        }
        .qkAppear()
    }

    private var productionCard: some View {
        QKCard {
            VStack(spacing: 12) {
                QKSectionHeader(title: "Production", icon: "oval.fill")
                HStack(spacing: 12) {
                    QKStat(value: "\(store.eggsTodayTotal())", label: "eggs today", color: QK.statusOK, icon: "sun.max.fill")
                    QKStat(value: "\(store.eggsCollectedAllTime())", label: "eggs total", color: QK.primary, icon: "tray.full.fill")
                    QKStat(value: "\(Int(store.overallLayRate()*100))%", label: "lay rate", color: QK.primary, icon: "percent")
                }
                HStack(spacing: 12) {
                    QKStat(value: String(format: "%.2f", store.feedTodayKg()), label: "feed kg/day", color: QK.olive, icon: "leaf.fill")
                    QKStat(value: String(format: "%.0f", store.feedKgUsedAllTime()), label: "feed kg total", color: QK.quailBrown, icon: "shippingbox.fill")
                }
            }
        }
    }

    private var financeCard: some View {
        let r = sales
        return QKCard {
            VStack(spacing: 12) {
                QKSectionHeader(title: "Finance", icon: "dollarsign.circle.fill")
                HStack(spacing: 12) {
                    QKStat(value: settings.money(r.revenue), label: "revenue", color: QK.statusOK, icon: "arrow.down.circle.fill")
                    QKStat(value: settings.money(r.feedCost), label: "feed cost", color: QK.quailBrown, icon: "leaf.fill")
                    QKStat(value: settings.money(r.margin), label: "margin",
                           color: r.margin >= 0 ? QK.statusOK : QK.danger, icon: "chart.line.uptrend.xyaxis")
                }
            }
        }
    }

    private var exportCard: some View {
        QKCard {
            VStack(spacing: 12) {
                QKSectionHeader(title: "Export", subtitle: "Share a report", icon: "square.and.arrow.up")
                QKButton(title: "Export PDF Report", icon: "doc.richtext") {
                    if let url = PDFExporter.report(store: store, settings: settings) {
                        shareItems = [url]; showShare = true
                    }
                }
                HStack(spacing: 12) {
                    QKButton(title: "Coveys CSV", icon: "tablecells", kind: .secondary) {
                        if let url = CSVExporter.write(CSVExporter.coveysCSV(store), name: "QuailKeep-Coveys.csv") {
                            shareItems = [url]; showShare = true
                        }
                    }
                    QKButton(title: "Sales CSV", icon: "tablecells", kind: .secondary) {
                        if let url = CSVExporter.write(CSVExporter.salesCSV(store), name: "QuailKeep-Sales.csv") {
                            shareItems = [url]; showShare = true
                        }
                    }
                }
            }
        }
    }

    private var historyLink: some View {
        HStack(spacing: 10) {
            Image(systemName: "clock.arrow.circlepath").foregroundColor(QK.primary).frame(width: 24)
            Text("Activity history").font(.system(size: 15, weight: .semibold)).foregroundColor(QK.textMain)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(QK.textMuted)
        }
        .padding(16).background(QK.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(QK.border, lineWidth: 1))
    }
}
