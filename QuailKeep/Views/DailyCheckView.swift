//
//  DailyCheckView.swift
//  QuailKeep
//
//  Quick daily welfare checklist per covey.
//

import SwiftUI

struct DailyCheckView: View {
    @EnvironmentObject var store: QuailStore
    var preselect: UUID? = nil
    @State private var selected: UUID?
    @State private var check = DailyCheck(coveyID: UUID(), date: Date())

    private var covey: Covey? { store.coveys.first { $0.id == selected } ?? store.coveys.first }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if store.coveys.isEmpty {
                        QKCard { QKEmptyState(icon: "checkmark.seal", title: "No coveys", message: "Add a covey to run a daily check.") }
                    } else {
                        picker
                        progressCard
                        checklistCard
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Daily Check")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if selected == nil { selected = preselect ?? store.coveys.first?.id }
            reload()
        }
    }

    private var picker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.coveys) { c in
                    QKChip(title: c.name, selected: (selected ?? store.coveys.first?.id) == c.id) {
                        selected = c.id; reload()
                    }
                }
            }
        }
    }

    private var progressCard: some View {
        QKCard {
            HStack(spacing: 16) {
                QKRing(progress: Double(check.doneCount) / 5.0, size: 84, lineWidth: 9,
                       tint: check.allDone ? QK.statusOK : QK.primary,
                       centerTop: "\(check.doneCount)/5", centerBottom: "done")
                VStack(alignment: .leading, spacing: 6) {
                    Text(check.allDone ? "All clear today" : "Check in progress")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(check.allDone ? QK.statusOK : QK.textMain)
                    Text("Tap each item as you go.").font(.system(size: 12)).foregroundColor(QK.textSecond)
                }
                Spacer()
            }
        }
        .qkAppear()
    }

    private var checklistCard: some View {
        QKCard {
            VStack(spacing: 4) {
                toggleRow("Feed & water topped up", "drop.fill", QK.primary, $check.feedWater)
                Divider().background(QK.divider)
                toggleRow("Temperature OK", "thermometer", QK.warn, $check.temperatureOK)
                Divider().background(QK.divider)
                toggleRow("Cage / pen clean", "sparkles", QK.olive, $check.cleanCage)
                Divider().background(QK.divider)
                toggleRow("Eggs collected", "oval.fill", QK.statusOK, $check.eggsCollected)
                Divider().background(QK.divider)
                toggleRow("No pecking / injuries", "checkmark.shield.fill", QK.quailBrown, $check.noPecking)
            }
        }
    }

    private func toggleRow(_ title: String, _ icon: String, _ color: Color, _ binding: Binding<Bool>) -> some View {
        Button {
            binding.wrappedValue.toggle()
            store.saveCheck(check)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundColor(color).frame(width: 24)
                Text(title).font(.system(size: 15)).foregroundColor(QK.textMain)
                Spacer()
                Image(systemName: binding.wrappedValue ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(binding.wrappedValue ? QK.statusOK : QK.textMuted)
            }
            .padding(.vertical, 10)
        }
        .buttonStyle(QKPressStyle())
    }

    private func reload() {
        if let id = selected { check = store.todayCheck(for: id) }
    }
}
