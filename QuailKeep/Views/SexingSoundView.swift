//
//  SexingSoundView.swift
//  QuailKeep
//
//  Sexing (Coturnix breast colour / vent) and male-crow noise notes.
//

import SwiftUI

struct SexingSoundView: View {
    @EnvironmentObject var store: QuailStore
    @State private var selected: UUID?
    @State private var note = ""
    @State private var saved = false

    private var covey: Covey? { store.coveys.first { $0.id == selected } ?? store.coveys.first }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    sexingCard
                    soundCard
                    if !store.coveys.isEmpty {
                        notesCard
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Sexing & Sound")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if selected == nil { selected = store.coveys.first?.id }
            note = covey?.notes ?? ""
        }
    }

    private var sexingCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                QKSectionHeader(title: "Sexing Coturnix", subtitle: "From ~3 weeks", icon: "circle.lefthalf.filled")
                method("Breast feathers", "Females show speckled/spotted breast feathers; males have plain rusty-brown breast.", "paintpalette.fill", QK.quailBrown)
                Divider().background(QK.divider)
                method("Vent check", "Males show a foam gland above the cloaca when pressed; females do not.", "magnifyingglass", QK.primary)
                Divider().background(QK.divider)
                method("Size", "Hens often run slightly heavier; not reliable alone.", "scalemass.fill", QK.olive)
                Text("Note: colour sexing works for wild-type Coturnix, not all colour morphs.")
                    .font(.system(size: 11)).foregroundColor(QK.textMuted)
            }
        }
        .qkAppear()
    }

    private func method(_ title: String, _ body: String, _ icon: String, _ color: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundColor(color).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                Text(body).font(.system(size: 12)).foregroundColor(QK.textSecond)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var soundCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                QKSectionHeader(title: "Male crow & neighbours", icon: "waveform")
                Text("Male Coturnix give a loud crowing call, especially at dawn and when establishing territory — a real issue in town.")
                    .font(.system(size: 13)).foregroundColor(QK.textSecond)
                    .fixedSize(horizontal: false, vertical: true)
                bullet("Keep fewer males if eggs are the goal — 1 male per 3–5 hens for fertility.")
                bullet("Remove or rehome extra crowing males early.")
                bullet("Lower light levels and covered cages reduce calling.")
            }
        }
    }

    private var notesCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Sexing notes").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.coveys) { c in
                            QKChip(title: c.name, selected: (selected ?? store.coveys.first?.id) == c.id) {
                                selected = c.id; note = c.notes; saved = false
                            }
                        }
                    }
                }
                ZStack(alignment: .topLeading) {
                    if note.isEmpty {
                        Text("e.g. 8 hens / 2 males, separated the loud one…")
                            .foregroundColor(QK.textMuted).font(.system(size: 13)).padding(.top, 8).padding(.leading, 4)
                    }
                    TextEditor(text: $note).frame(height: 90).foregroundColor(QK.textMain)
                }
                .padding(8).background(QK.bgSecondary).cornerRadius(12)
                QKButton(title: saved ? "Saved ✓" : "Save Note", icon: saved ? "checkmark" : "square.and.arrow.down") {
                    if var c = covey { c.notes = note; store.updateCovey(c); saved = true }
                }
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
