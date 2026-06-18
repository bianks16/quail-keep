//
//  CoveyDetailView.swift
//  QuailKeep
//
//  Full covey card: cycle, lay, feed, weight, density, photo, edit & delete.
//

import SwiftUI

struct CoveyDetailView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @Environment(\.presentationMode) var presentationMode
    let coveyID: UUID

    @State private var showEdit = false
    @State private var showPicker = false
    @State private var showDelete = false

    private var covey: Covey? { store.coveys.first { $0.id == coveyID } }

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                if let c = covey {
                    VStack(spacing: 16) {
                        headerCard(c)
                        metricsGrid(c)
                        densityCard(c)
                        navLinks(c)
                        if !c.notes.isEmpty { notesCard(c) }
                        actions(c)
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
                } else {
                    QKEmptyState(icon: "tray", title: "Covey removed", message: "")
                }
            }
        }
        .navigationTitle(covey?.name ?? "Covey")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEdit) { if let c = covey { AddCoveyView(editing: c) } }
        .sheet(isPresented: $showPicker) {
            PhotoPicker { img in
                if var c = covey {
                    ImageStore.delete(c.photoFile)
                    c.photoFile = ImageStore.save(img)
                    store.updateCovey(c)
                }
            }
        }
        .alert(isPresented: $showDelete) {
            Alert(title: Text("Delete \(covey?.name ?? "covey")?"),
                  message: Text("This removes the covey and all its logs."),
                  primaryButton: .destructive(Text("Delete")) {
                      if let c = covey { store.deleteCovey(c); presentationMode.wrappedValue.dismiss() }
                  },
                  secondaryButton: .cancel())
        }
    }

    private func headerCard(_ c: Covey) -> some View {
        let stage = CycleEngine.stage(c)
        return QKCard {
            VStack(spacing: 12) {
                ZStack {
                    if let img = ImageStore.load(c.photoFile) {
                        Image(uiImage: img).resizable().scaledToFill()
                            .frame(height: 150).frame(maxWidth: .infinity).clipped().cornerRadius(14)
                    } else {
                        RoundedRectangle(cornerRadius: 14).fill(QK.heroGradient).frame(height: 150)
                            .overlay(QuailMark(size: 80))
                    }
                    Button { showPicker = true } label: {
                        Image(systemName: "camera.fill").foregroundColor(.white)
                            .padding(8).background(Circle().fill(QK.primary))
                    }
                    .buttonStyle(QKPressStyle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(8)
                }
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(c.line.longTitle).font(.system(size: 16, weight: .bold)).foregroundColor(QK.textMain)
                        Text("\(c.count) birds · \(c.purpose.title) · \(c.setup.title)")
                            .font(.system(size: 12)).foregroundColor(QK.textSecond)
                    }
                    Spacer()
                    QKStatusPill(text: stage.title, color: stage.color)
                }
            }
        }
        .qkAppear()
    }

    private func metricsGrid(_ c: Covey) -> some View {
        let eggs = store.eggsToday(c.id)
        let lay = LayEngine.evaluate(eggsToday: eggs, count: c.count, line: c.line)
        let feed = FeedEngine.evaluate(c, currentProtein: settings.currentFeedProtein)
        let weight = WeightEngine.evaluate(c, logs: store.weightLogs(for: c.id))
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            QKStat(value: "wk \(Int(CycleEngine.ageWeeks(c)))", label: "age (\(CycleEngine.ageDays(c)) d)", color: stageColor(c), icon: "calendar")
            QKStat(value: c.purpose == .meat ? "—" : "\(eggs)", label: "eggs today", color: lay.status.color, icon: "oval.fill")
            QKStat(value: "\(Int(feed.dailyKg*1000)) g", label: "feed/day", color: QK.olive, icon: "leaf.fill")
            QKStat(value: "\(Int(weight.current)) g", label: "avg weight", color: QK.quailBrown, icon: "scalemass.fill")
        }
    }

    private func stageColor(_ c: Covey) -> Color { CycleEngine.stage(c).color }

    private func densityCard(_ c: Covey) -> some View {
        let res = DensityEngine.evaluate(c)
        return QKCard {
            HStack(spacing: 12) {
                Image(systemName: "square.grid.3x3.fill").foregroundColor(res.status.color).font(.system(size: 22))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Density \(Int(res.cm2PerBird)) cm²/bird").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                    Text(res.status == .normal ? "Within comfort range" : res.advisory)
                        .font(.system(size: 11)).foregroundColor(QK.textSecond).lineLimit(2)
                }
                Spacer()
                QKStatusPill(text: res.status.title, color: res.status.color)
            }
        }
    }

    private func navLinks(_ c: Covey) -> some View {
        VStack(spacing: 10) {
            NavigationLink(destination: DailyCheckView(preselect: c.id)) { linkRow("Daily Check", "checkmark.seal.fill", QK.olive) }
                .buttonStyle(QKPressStyle())
            NavigationLink(destination: EggLayView()) { linkRow("Egg Lay", "oval.fill", QK.statusOK) }
                .buttonStyle(QKPressStyle())
            NavigationLink(destination: HighProteinFeedView()) { linkRow("Feed", "leaf.fill", QK.olive) }
                .buttonStyle(QKPressStyle())
        }
    }

    private func linkRow(_ t: String, _ icon: String, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(color).frame(width: 24)
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(QK.textMuted)
        }
        .padding(14).background(QK.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(QK.border, lineWidth: 1))
    }

    private func notesCard(_ c: Covey) -> some View {
        QKCard {
            VStack(alignment: .leading, spacing: 6) {
                Text("Notes").font(.system(size: 13, weight: .bold)).foregroundColor(QK.textSecond)
                Text(c.notes).font(.system(size: 13)).foregroundColor(QK.textMain)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func actions(_ c: Covey) -> some View {
        HStack(spacing: 12) {
            QKButton(title: "Edit", icon: "pencil", kind: .secondary) { showEdit = true }
            QKButton(title: "Delete", icon: "trash", kind: .danger) { showDelete = true }
        }
    }
}
