//
//  IncubationView.swift
//  QuailKeep
//
//  Short quail incubation (16–18 days): countdown, turning, lockdown, hatch.
//

import SwiftUI

struct IncubationView: View {
    @EnvironmentObject var store: QuailStore
    @State private var showAdd = false

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        QKButton(title: "Set New Batch", icon: "plus") { showAdd = true }
                        if store.batches.isEmpty {
                            QKCard { QKEmptyState(icon: "timer", title: "No batches",
                                                  message: "Set a batch of eggs — quail hatch in just 16–18 days.") }
                        } else {
                            ForEach(store.batches.sorted { $0.setDate > $1.setDate }) { b in
                                NavigationLink(destination: IncubationDetailView(batchID: b.id)) {
                                    batchCard(b)
                                }.buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 96)
                }
            }
            .navigationTitle("Incubation")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showAdd) { AddBatchView() }
    }

    private func batchCard(_ b: IncubationBatch) -> some View {
        let p = IncubationEngine.progress(b)
        return QKCard {
            HStack(spacing: 16) {
                QKRing(progress: p.progress, size: 84, lineWidth: 9,
                       tint: b.status == .active ? QK.primary : b.status.color,
                       centerTop: b.status == .active ? "\(p.daysToHatch)" : "✓",
                       centerBottom: b.status == .active ? "days" : b.status.title)
                VStack(alignment: .leading, spacing: 5) {
                    Text(b.name).font(.system(size: 16, weight: .bold)).foregroundColor(QK.textMain)
                    Text("\(b.eggCount) eggs · \(b.line.title) · \(b.totalDays) d").font(.system(size: 12)).foregroundColor(QK.textSecond)
                    if b.status == .active {
                        QKStatusPill(text: p.inLockdown ? "Lockdown" : "Day \(p.dayIndex)/\(p.totalDays)",
                                     color: p.inLockdown ? QK.danger : QK.primary)
                    } else {
                        QKStatusPill(text: b.status.title, color: b.status.color)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(QK.textMuted)
            }
        }
    }
}

// MARK: - Add batch

struct AddBatchView: View {
    @EnvironmentObject var store: QuailStore
    @Environment(\.presentationMode) var presentationMode

    @State private var name = ""
    @State private var line: QuailLine = .coturnix
    @State private var eggCount = 24
    @State private var setDate = Date()
    @State private var turns = 4

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        QKCard {
                            VStack(alignment: .leading, spacing: 14) {
                                QKField(label: "Batch name", placeholder: "e.g. Spring hatch", text: $name)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Line").font(.system(size: 13, weight: .semibold)).foregroundColor(QK.textSecond)
                                    HStack(spacing: 8) {
                                        ForEach(QuailLine.allCases) { l in
                                            QKChip(title: l.title, selected: line == l) { line = l }
                                        }
                                    }
                                    Text("\(line.preset.incubationDays)-day incubation · lockdown day \(max(1, line.preset.incubationDays - 3))")
                                        .font(.system(size: 12)).foregroundColor(QK.textSecond)
                                }
                                HStack {
                                    Text("Eggs").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                                    Spacer()
                                    Stepper("\(eggCount)", value: $eggCount, in: 1...500, step: 1).fixedSize()
                                }
                                HStack {
                                    Text("Turns / day").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                                    Spacer()
                                    Stepper("\(turns)", value: $turns, in: 2...8).fixedSize()
                                }
                                DatePicker("Set date", selection: $setDate, displayedComponents: .date)
                                    .font(.system(size: 14, weight: .semibold)).accentColor(QK.primary)
                            }
                        }
                        QKCard {
                            HStack {
                                Image(systemName: "calendar.badge.clock").foregroundColor(QK.primary)
                                Text("Hatch due").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                                Spacer()
                                Text(hatchString).font(.system(size: 14, weight: .bold)).foregroundColor(QK.primaryActive)
                            }
                        }
                    }
                    .padding(16).padding(.bottom, 30)
                }
            }
            .navigationTitle("New Batch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(QK.textSecond)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: save) { Text("Save").fontWeight(.bold) }.foregroundColor(QK.primaryActive)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var hatchString: String {
        let d = Calendar.current.date(byAdding: .day, value: line.preset.incubationDays, to: setDate) ?? setDate
        let df = DateFormatter(); df.dateStyle = .medium
        return df.string(from: d)
    }

    private func save() {
        let finalName = name.trimmingCharacters(in: .whitespaces).isEmpty ? "Batch \(store.batches.count + 1)" : name
        let b = IncubationBatch(name: finalName, line: line, eggCount: eggCount, setDate: setDate, turnsPerDay: turns)
        store.addBatch(b)
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Detail

struct IncubationDetailView: View {
    @EnvironmentObject var store: QuailStore
    @Environment(\.presentationMode) var presentationMode
    let batchID: UUID
    @State private var hatchedCount = ""
    @State private var showDelete = false

    private var batch: IncubationBatch? { store.batches.first { $0.id == batchID } }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                if let b = batch {
                    let p = IncubationEngine.progress(b)
                    VStack(spacing: 16) {
                        countdownCard(b, p)
                        conditionsCard(p)
                        scheduleCard(b)
                        if b.status == .active { hatchActionCard(b) }
                        QKButton(title: "Delete Batch", icon: "trash", kind: .danger) { showDelete = true }
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
                } else {
                    QKEmptyState(icon: "timer", title: "Batch removed", message: "")
                }
            }
        }
        .navigationTitle(batch?.name ?? "Batch")
        .navigationBarTitleDisplayMode(.inline)
        .alert(isPresented: $showDelete) {
            Alert(title: Text("Delete batch?"),
                  message: Text("This removes the batch and its hatch reminder."),
                  primaryButton: .destructive(Text("Delete")) {
                      if let b = batch { store.deleteBatch(b); presentationMode.wrappedValue.dismiss() }
                  },
                  secondaryButton: .cancel())
        }
    }

    private func countdownCard(_ b: IncubationBatch, _ p: IncubationProgress) -> some View {
        QKCard {
            VStack(spacing: 12) {
                QKRing(progress: p.progress, size: 150, lineWidth: 16,
                       tint: p.inLockdown ? QK.danger : QK.primary,
                       centerTop: b.status == .active ? "\(p.daysToHatch)" : "✓",
                       centerBottom: b.status == .active ? "days to hatch" : b.status.title)
                Text(p.phaseText).font(.system(size: 15, weight: .bold)).foregroundColor(QK.textMain)
                Text("Day \(p.dayIndex) of \(p.totalDays) · \(b.eggCount) eggs")
                    .font(.system(size: 13)).foregroundColor(QK.textSecond)
            }.frame(maxWidth: .infinity)
        }
        .qkAppear()
    }

    private func conditionsCard(_ p: IncubationProgress) -> some View {
        QKCard {
            HStack(spacing: 12) {
                QKStat(value: String(format: "%.1f°C", p.tempC), label: "temperature", color: QK.danger, icon: "thermometer")
                QKStat(value: p.humidity, label: "humidity", color: QK.primary, icon: "humidity.fill")
            }
        }
    }

    private func scheduleCard(_ b: IncubationBatch) -> some View {
        let df = DateFormatter(); df.dateStyle = .medium
        return QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Schedule", icon: "calendar")
                row("Set", df.string(from: b.setDate), "tray.and.arrow.down.fill", QK.olive)
                Divider().background(QK.divider)
                row("Turning until", "day \(b.lockdownDay)", "arrow.triangle.2.circlepath", QK.primary)
                Divider().background(QK.divider)
                row("Lockdown", df.string(from: b.lockdownDate), "lock.fill", QK.danger)
                Divider().background(QK.divider)
                row("Hatch", df.string(from: b.hatchDate), "sparkles", QK.statusOK)
            }
        }
    }

    private func row(_ a: String, _ b: String, _ icon: String, _ c: Color) -> some View {
        HStack {
            Image(systemName: icon).foregroundColor(c).frame(width: 24)
            Text(a).font(.system(size: 14)).foregroundColor(QK.textSecond)
            Spacer()
            Text(b).font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
        }
    }

    private func hatchActionCard(_ b: IncubationBatch) -> some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Mark hatched").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                HStack(spacing: 10) {
                    TextField("chicks hatched", text: $hatchedCount)
                        .keyboardType(.numberPad)
                        .padding(12).background(QK.bgSecondary).cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(QK.border, lineWidth: 1))
                    QKButton(title: "Hatch", icon: "checkmark", kind: .olive, fullWidth: false) {
                        let n = Int(hatchedCount) ?? 0
                        store.markHatched(b, hatched: n)
                    }
                }
            }
        }
    }
}
