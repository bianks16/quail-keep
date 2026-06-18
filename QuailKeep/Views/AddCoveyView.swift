//
//  AddCoveyView.swift
//  QuailKeep
//
//  Add / edit a covey. Presented as a sheet.
//

import SwiftUI

struct AddCoveyView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @Environment(\.presentationMode) var presentationMode

    var editing: Covey? = nil

    @State private var name = ""
    @State private var line: QuailLine = .coturnix
    @State private var purpose: QuailPurpose = .eggs
    @State private var setup: SetupType = .cage
    @State private var count = 30
    @State private var area: Double = 2000
    @State private var hatchDate = Date()
    @State private var notes = ""

    private var perBird: Double { count > 0 ? area / Double(count) : area }

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        QKCard {
                            VStack(alignment: .leading, spacing: 14) {
                                QKField(label: "Covey name", placeholder: "e.g. Layer cage A", text: $name)
                                pickerRow("Line", QuailLine.allCases.map { ($0.title, $0 == line) }) { i in
                                    line = QuailLine.allCases[i]
                                }
                                Text(line.longTitle).font(.system(size: 12)).foregroundColor(QK.textSecond)
                                pickerRow("Purpose", QuailPurpose.allCases.map { ($0.title, $0 == purpose) }) { i in
                                    purpose = QuailPurpose.allCases[i]
                                }
                                pickerRow("Setup", SetupType.allCases.map { ($0.title, $0 == setup) }) { i in
                                    setup = SetupType.allCases[i]
                                }
                            }
                        }

                        QKCard {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("Birds").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                                    Spacer()
                                    Stepper("\(count)", value: $count, in: 1...5000, step: 5)
                                        .fixedSize()
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("Area").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                                        Spacer()
                                        Text(String(format: "%.1f m² · %.0f cm²/bird", area/10000, perBird))
                                            .font(.system(size: 13, weight: .bold)).foregroundColor(QK.primaryActive)
                                    }
                                    Slider(value: $area, in: 300...30000, step: 100).accentColor(QK.primary)
                                    Text(perBird < setup.recommendedCm2(for: line) ? "Below the \(Int(setup.recommendedCm2(for: line))) cm²/bird quail limit" : "Within the quail comfort range")
                                        .font(.system(size: 12))
                                        .foregroundColor(perBird < setup.recommendedCm2(for: line) ? QK.danger : QK.statusOK)
                                }
                                DatePicker("Hatch / placement", selection: $hatchDate, in: ...Date(), displayedComponents: .date)
                                    .font(.system(size: 14, weight: .semibold))
                                    .accentColor(QK.primary)
                            }
                        }

                        QKCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Notes").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textSecond)
                                ZStack(alignment: .topLeading) {
                                    if notes.isEmpty {
                                        Text("Source, batch, observations…").foregroundColor(QK.textMuted)
                                            .font(.system(size: 14)).padding(.top, 8).padding(.leading, 4)
                                    }
                                    TextEditor(text: $notes)
                                        .frame(height: 80)
                                        .foregroundColor(QK.textMain)
                                }
                            }
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle(editing == nil ? "Add Covey" : "Edit Covey")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                        .foregroundColor(QK.textSecond)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: save) { Text("Save").fontWeight(.bold) }
                        .foregroundColor(QK.primaryActive)
                }
            }
            .onAppear(perform: load)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func pickerRow(_ title: String, _ options: [(String, Bool)], onSelect: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundColor(QK.textSecond)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(0..<options.count, id: \.self) { i in
                        QKChip(title: options[i].0, selected: options[i].1) { onSelect(i) }
                    }
                }
            }
        }
    }

    private func load() {
        guard let c = editing else {
            line = settings.defaultLine; purpose = settings.defaultPurpose; setup = settings.defaultSetup
            return
        }
        name = c.name; line = c.line; purpose = c.purpose; setup = c.setup
        count = c.count; area = c.areaCm2; hatchDate = c.hatchDate; notes = c.notes
    }

    private func save() {
        let finalName = name.trimmingCharacters(in: .whitespaces).isEmpty ? "Covey \(store.coveys.count + 1)" : name
        if var c = editing {
            c.name = finalName; c.line = line; c.purpose = purpose; c.setup = setup
            c.count = count; c.areaCm2 = area; c.hatchDate = hatchDate; c.notes = notes
            store.updateCovey(c)
        } else {
            let c = Covey(name: finalName, line: line, purpose: purpose, setup: setup,
                          count: count, hatchDate: hatchDate, areaCm2: area, notes: notes)
            store.addCovey(c)
        }
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Log Eggs sheet

struct LogEggsView: View {
    @EnvironmentObject var store: QuailStore
    @Environment(\.presentationMode) var presentationMode

    @State private var selected: UUID?
    @State private var count = 0

    private var coveysWithLay: [Covey] { store.coveys.filter { $0.purpose != .meat } }
    private var covey: Covey? { store.coveys.first { $0.id == selected } }

    var body: some View {
        NavigationView {
            ZStack {
                QK.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        if store.coveys.isEmpty {
                            QKCard { QKEmptyState(icon: "oval", title: "No coveys", message: "Add a covey first.") }
                        } else {
                            QKCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("Covey").font(.system(size: 13, weight: .semibold)).foregroundColor(QK.textSecond)
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(store.coveys) { c in
                                                QKChip(title: c.name, selected: selected == c.id) {
                                                    selected = c.id
                                                    count = store.eggsToday(c.id)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            if let c = covey {
                                QKCard {
                                    VStack(spacing: 14) {
                                        Text("Eggs today").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textSecond)
                                        Text("\(count)").font(.system(size: 52, weight: .heavy)).foregroundColor(QK.primary)
                                        HStack(spacing: 16) {
                                            stepButton("minus") { if count > 0 { count -= 1 } }
                                            stepButton("plus") { count += 1 }
                                        }
                                        let expected = LayEngine.expectedDaily(count: c.count, line: c.line)
                                        Text("Quail target ≈ \(expected) eggs (\(Int(c.line.preset.targetLayRate*100))% of \(c.count))")
                                            .font(.system(size: 12)).foregroundColor(QK.textSecond)
                                        let lay = LayEngine.evaluate(eggsToday: count, count: c.count, line: c.line)
                                        QKStatusPill(text: "\(Int(lay.rate*100))% lay · \(lay.status.title)", color: lay.status.color)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Log Eggs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(QK.textSecond)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: save) { Text("Save").fontWeight(.bold) }
                        .foregroundColor(QK.primaryActive)
                        .disabled(covey == nil)
                }
            }
            .onAppear {
                if selected == nil { selected = coveysWithLay.first?.id ?? store.coveys.first?.id }
                if let id = selected { count = store.eggsToday(id) }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 20, weight: .bold)).foregroundColor(QK.onPrimary)
                .frame(width: 54, height: 54).background(QK.primary).clipShape(Circle())
        }.buttonStyle(QKPressStyle())
    }

    private func save() {
        guard let id = selected else { return }
        store.logEggs(coveyID: id, count: count)
        presentationMode.wrappedValue.dismiss()
    }
}
