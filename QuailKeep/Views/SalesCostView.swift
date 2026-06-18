//
//  SalesCostView.swift
//  QuailKeep
//
//  Sell eggs / carcasses, track feed cost and short-cycle margin.
//

import SwiftUI

struct SalesCostView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings

    @State private var kind: SaleKind = .eggs
    @State private var qty = ""
    @State private var price = ""

    private var result: SalesResult {
        SalesEngine.evaluate(sales: store.sales,
                             feedKgUsed: store.feedKgUsedAllTime(),
                             feedPricePerKg: settings.feedPricePerKg,
                             eggsCollected: store.eggsCollectedAllTime())
    }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    summaryCard
                    addCard
                    listCard
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Sales & Cost")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var summaryCard: some View {
        let r = result
        return QKCard {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    QKStat(value: settings.money(r.revenue), label: "revenue", color: QK.statusOK, icon: "arrow.down.circle.fill")
                    QKStat(value: settings.money(r.feedCost), label: "feed cost", color: QK.quailBrown, icon: "leaf.fill")
                }
                HStack(spacing: 12) {
                    QKStat(value: settings.money(r.margin), label: "margin",
                           color: r.margin >= 0 ? QK.statusOK : QK.danger, icon: "chart.line.uptrend.xyaxis")
                    QKStat(value: settings.money(r.costPerEgg), label: "cost / egg", color: QK.primary, icon: "oval.fill")
                }
                HStack {
                    Text("Feed price").font(.system(size: 13)).foregroundColor(QK.textSecond)
                    Spacer()
                    Text("\(settings.currency)/kg").font(.system(size: 12)).foregroundColor(QK.textMuted)
                    Stepper(value: Binding(get: { settings.feedPricePerKg }, set: { settings.feedPricePerKg = $0 }),
                            in: 0...50, step: 0.1) {
                        Text(String(format: "%.1f", settings.feedPricePerKg))
                            .font(.system(size: 15, weight: .bold)).foregroundColor(QK.primaryActive)
                    }
                }
            }
        }
        .qkAppear()
    }

    private var addCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Record a sale").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                HStack(spacing: 8) {
                    ForEach(SaleKind.allCases) { k in
                        QKChip(title: k.title, icon: k.icon, selected: kind == k) { kind = k }
                    }
                }
                HStack(spacing: 10) {
                    TextField("qty", text: $qty).keyboardType(.numberPad)
                        .padding(12).background(QK.bgSecondary).cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(QK.border, lineWidth: 1))
                    TextField("unit price", text: $price).keyboardType(.decimalPad)
                        .padding(12).background(QK.bgSecondary).cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(QK.border, lineWidth: 1))
                }
                QKButton(title: "Add Sale", icon: "plus") {
                    if let q = Int(qty), q > 0, let p = Double(price), p >= 0 {
                        store.addSale(SaleRecord(kind: kind, quantity: q, unitPrice: p, date: Date()))
                        qty = ""; price = ""
                    }
                }
            }
        }
    }

    private var listCard: some View {
        let df = DateFormatter(); df.dateStyle = .medium
        return QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Recent sales", icon: "list.bullet.rectangle")
                if store.sales.isEmpty {
                    Text("No sales recorded yet.").font(.system(size: 13)).foregroundColor(QK.textSecond)
                } else {
                    ForEach(store.sales.sorted { $0.date > $1.date }) { s in
                        HStack {
                            Image(systemName: s.kind.icon).foregroundColor(QK.primary).frame(width: 22)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(s.quantity) \(s.kind.unit)").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                                Text(df.string(from: s.date)).font(.system(size: 11)).foregroundColor(QK.textMuted)
                            }
                            Spacer()
                            Text(settings.money(s.total)).font(.system(size: 14, weight: .bold)).foregroundColor(QK.statusOK)
                            Button { store.deleteSale(s) } label: {
                                Image(systemName: "trash").foregroundColor(QK.danger).font(.system(size: 13))
                            }.buttonStyle(QKPressStyle())
                        }
                        Divider().background(QK.divider)
                    }
                }
            }
        }
    }
}
