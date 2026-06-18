//
//  OnboardingView.swift
//  QuailKeep
//
//  Four interactive onboarding screens. Each configures the app and uses a
//  distinct gesture: tap-burst, drag, gyro parallax, long-press.
//

import SwiftUI
import CoreMotion

// MARK: - Gyro parallax helper

final class ParallaxMotion: ObservableObject {
    @Published var roll: Double = 0
    @Published var pitch: Double = 0
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self = self, let m = motion else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                self.roll = m.attitude.roll
                self.pitch = m.attitude.pitch
            }
        }
    }
    func stop() {
        manager.stopDeviceMotionUpdates()
        roll = 0; pitch = 0
    }
}

// MARK: - Onboarding root

struct OnboardingView: View {
    @EnvironmentObject var store: QuailStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifier: NotificationManager

    @State private var page = 0
    @State private var purpose: QuailPurpose = .eggs
    @State private var line: QuailLine = .coturnix
    @State private var setup: SetupType = .cage
    @State private var area: Double = 2000     // cm²
    @State private var count: Int = 30
    @State private var ageDays: Double = 7

    private let titles = ["Set Purpose", "Set Line", "Set Setup", "Start Keeping"]

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()

            TabView(selection: $page) {
                O1Purpose(purpose: $purpose).tag(0)
                O2Line(line: $line).tag(1)
                O3Setup(setup: $setup, area: $area, count: count).tag(2)
                O4Flock(count: $count, ageDays: $ageDays, onStart: { finish(seed: true) }).tag(3)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .animation(.easeInOut, value: page)

            VStack {
                HStack {
                    Spacer()
                    Button("Skip") { finish(seed: false) }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(QK.textSecond)
                        .padding()
                }
                Spacer()
                controls
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ForEach(0..<4) { i in
                    Capsule()
                        .fill(i == page ? QK.primary : QK.border)
                        .frame(width: i == page ? 22 : 8, height: 8)
                }
            }
            QKButton(title: titles[page], icon: page == 3 ? "checkmark.circle.fill" : "arrow.right") {
                if page < 3 {
                    withAnimation { page += 1 }
                } else {
                    finish(seed: true)
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.bottom, 28)
    }

    private func finish(seed: Bool) {
        settings.defaultLine = line
        settings.defaultPurpose = purpose
        settings.defaultSetup = setup
        if seed {
            let hatch = Calendar.current.date(byAdding: .day, value: -Int(ageDays), to: Date()) ?? Date()
            let covey = Covey(name: "My First Covey", line: line, purpose: purpose,
                              setup: setup, count: count, hatchDate: hatch, areaCm2: area)
            store.addCovey(covey)
        }
        notifier.requestAuthorization()
        withAnimation { settings.hasCompletedOnboarding = true }
    }
}

// MARK: - O1 Purpose (tap-to-burst)

private struct O1Purpose: View {
    @Binding var purpose: QuailPurpose
    @State private var burst = false
    @State private var heroPulse = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                ForEach(0..<10, id: \.self) { i in
                    Circle()
                        .fill(QK.quailBrown.opacity(0.7))
                        .frame(width: 8, height: 8)
                        .offset(x: burst ? cos(Double(i) / 10 * .pi * 2) * 90 : 0,
                                y: burst ? sin(Double(i) / 10 * .pi * 2) * 90 : 0)
                        .opacity(burst ? 0 : 1)
                }
                Circle()
                    .fill(QK.heroGradient)
                    .frame(width: 150, height: 150)
                    .scaleEffect(heroPulse ? 1.05 : 0.95)
                Image(systemName: purpose.icon)
                    .font(.system(size: 56))
                    .foregroundColor(QK.primaryActive)
            }
            .frame(height: 170)
            .onTapGesture { triggerBurst() }

            VStack(spacing: 6) {
                Text("What's this covey for?")
                    .font(.system(size: 24, weight: .bold)).foregroundColor(QK.textMain)
                Text("Tap the badge — your goal sets the targets and cycle.")
                    .font(.system(size: 14)).foregroundColor(QK.textSecond)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(QuailPurpose.allCases) { p in
                    purposeCard(p)
                }
            }
            .padding(.horizontal, 24)

            Spacer(); Spacer()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { heroPulse = true }
        }
        .onDisappear { heroPulse = false; burst = false }
    }

    private func purposeCard(_ p: QuailPurpose) -> some View {
        Button {
            purpose = p
            triggerBurst()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: p.icon).font(.system(size: 22))
                Text(p.title).font(.system(size: 15, weight: .bold))
                Text(p.blurb).font(.system(size: 11)).multilineTextAlignment(.center)
                    .foregroundColor(QK.textSecond).lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 96)
            .padding(10)
            .foregroundColor(purpose == p ? QK.onPrimary : QK.textMain)
            .background(purpose == p ? QK.primary : QK.card)
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(purpose == p ? QK.primaryActive : QK.border, lineWidth: 1))
        }
        .buttonStyle(QKPressStyle())
    }

    private func triggerBurst() {
        burst = false
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.6)) { burst = true }
        }
    }
}

// MARK: - O2 Line (drag gesture)

private struct O2Line: View {
    @Binding var line: QuailLine
    @State private var dragOffset: CGSize = .zero
    @State private var dropped = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("Pick your line")
                .font(.system(size: 24, weight: .bold)).foregroundColor(QK.textMain)
            Text("Drag the egg to feel it, then tap a line — sizes, lay rate and incubation days all shift.")
                .font(.system(size: 14)).foregroundColor(QK.textSecond)
                .multilineTextAlignment(.center).padding(.horizontal, 28)

            // draggable egg
            SpeckledEgg(size: 92)
                .scaleEffect(dropped ? 1.12 : 1)
                .offset(dragOffset)
                .gesture(
                    DragGesture()
                        .onChanged { v in dragOffset = v.translation }
                        .onEnded { _ in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
                                dragOffset = .zero; dropped = true
                            }
                            DispatchQueue.main.async {
                                withAnimation(.easeOut(duration: 0.4)) { dropped = false }
                            }
                        }
                )
                .frame(height: 110)

            VStack(spacing: 10) {
                ForEach(QuailLine.allCases) { l in lineRow(l) }
            }
            .padding(.horizontal, 24)
            Spacer(); Spacer()
        }
    }

    private func lineRow(_ l: QuailLine) -> some View {
        let preset = l.preset
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { line = l }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: line == l ? "largecircle.fill.circle" : "circle")
                    .foregroundColor(line == l ? QK.primary : QK.textMuted)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l.longTitle).font(.system(size: 16, weight: .bold)).foregroundColor(QK.textMain)
                    Text("Lay \(Int(preset.targetLayRate*100))% · \(Int(preset.adultWeightG)) g · incubate \(preset.incubationDays) d")
                        .font(.system(size: 12)).foregroundColor(QK.textSecond)
                }
                Spacer()
            }
            .padding(14)
            .background(line == l ? QK.cardHover : QK.card)
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(line == l ? QK.primary : QK.border, lineWidth: line == l ? 2 : 1))
        }
        .buttonStyle(QKPressStyle())
    }
}

// MARK: - O3 Setup (gyro parallax)

private struct O3Setup: View {
    @Binding var setup: SetupType
    @Binding var area: Double
    let count: Int
    @StateObject private var motion = ParallaxMotion()

    private var perBird: Double { count > 0 ? area / Double(count) : area }

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            // parallax stacked cages
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(QK.bgSecondary)
                    .frame(width: 200, height: 150)
                ForEach(0..<3) { i in
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(QK.primary.opacity(0.7), lineWidth: 2)
                        .background(RoundedRectangle(cornerRadius: 12).fill(QK.card))
                        .frame(width: 150, height: 38)
                        .overlay(
                            HStack(spacing: 8) {
                                ForEach(0..<4) { _ in Circle().fill(QK.quailBrown.opacity(0.5)).frame(width: 10, height: 10) }
                            })
                        .offset(x: CGFloat(motion.roll) * CGFloat(20 + i*14),
                                y: CGFloat(i - 1) * 44 + CGFloat(motion.pitch) * CGFloat(8 + i*4))
                }
            }
            .frame(height: 170)

            Text("How are they housed?")
                .font(.system(size: 24, weight: .bold)).foregroundColor(QK.textMain)
            Text("Tilt your phone to peek at the cages. Setup drives the density limit.")
                .font(.system(size: 14)).foregroundColor(QK.textSecond)
                .multilineTextAlignment(.center).padding(.horizontal, 28)

            HStack(spacing: 12) {
                ForEach(SetupType.allCases) { s in
                    QKChip(title: s.title, icon: s.icon, selected: setup == s) {
                        withAnimation { setup = s }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Total area").font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textSecond)
                    Spacer()
                    Text(String(format: "%.1f m² · %.0f cm²/bird", area/10000, perBird))
                        .font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                }
                Slider(value: $area, in: 500...20000, step: 100)
                    .accentColor(QK.primary)
                Text(perBird < setup.recommendedCm2(for: .coturnix) ? "Tight for quail at this flock size" : "Comfortable spacing")
                    .font(.system(size: 12))
                    .foregroundColor(perBird < setup.recommendedCm2(for: .coturnix) ? QK.danger : QK.statusOK)
            }
            .padding(.horizontal, 24)

            Spacer(); Spacer()
        }
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
    }
}

// MARK: - O4 Flock (long-press)

private struct O4Flock: View {
    @Binding var count: Int
    @Binding var ageDays: Double
    let onStart: () -> Void

    @State private var pressing = false
    @State private var holdProgress: CGFloat = 0

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().stroke(QK.bgDepth, lineWidth: 10).frame(width: 150, height: 150)
                Circle().trim(from: 0, to: holdProgress)
                    .stroke(QK.primary, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90)).frame(width: 150, height: 150)
                VStack(spacing: 2) {
                    QuailMark(size: 56)
                    Text(pressing ? "Hatching…" : "Hold to start")
                        .font(.system(size: 12, weight: .semibold)).foregroundColor(QK.textSecond)
                }
            }
            .scaleEffect(pressing ? 1.06 : 1)
            .onLongPressGesture(minimumDuration: 0.9, pressing: { p in
                pressing = p
                withAnimation(.linear(duration: p ? 0.9 : 0.2)) { holdProgress = p ? 1 : 0 }
            }, perform: { onStart() })

            Text("Your starting flock")
                .font(.system(size: 24, weight: .bold)).foregroundColor(QK.textMain)
            Text("Set how many birds and their age — that places you on the cycle. Hold the quail to begin.")
                .font(.system(size: 14)).foregroundColor(QK.textSecond)
                .multilineTextAlignment(.center).padding(.horizontal, 28)

            QKCard {
                VStack(spacing: 16) {
                    HStack {
                        Text("Birds").font(.system(size: 15, weight: .semibold)).foregroundColor(QK.textMain)
                        Spacer()
                        Stepper(value: $count, in: 1...2000, step: 5) {
                            Text("\(count)").font(.system(size: 17, weight: .bold)).foregroundColor(QK.primary)
                        }
                        .labelsHidden()
                        Text("\(count)").font(.system(size: 17, weight: .bold)).foregroundColor(QK.primary)
                    }
                    Divider().background(QK.divider)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Age").font(.system(size: 15, weight: .semibold)).foregroundColor(QK.textMain)
                            Spacer()
                            Text("\(Int(ageDays)) days (wk \(Int(ageDays/7)))")
                                .font(.system(size: 15, weight: .bold)).foregroundColor(QK.primary)
                        }
                        Slider(value: $ageDays, in: 0...84, step: 1).accentColor(QK.primary)
                    }
                }
            }
            .padding(.horizontal, 24)
            Spacer(); Spacer()
        }
        .onDisappear { pressing = false; holdProgress = 0 }
    }
}
