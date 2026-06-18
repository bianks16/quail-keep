//
//  LaunchView.swift
//  QuailKeep
//
//  Thematic splash: speckled quail egg rocking beside a little quail, on a
//  drifting beige gradient. Staged by a single coordinator timer, ≥2.5 s,
//  with a designed exit. All looping animation state is reset on disappear.
//

import SwiftUI

struct LaunchView: View {
    @Binding var isActive: Bool

    // master visibility — cuts looping animations on teardown
    @State private var isVisible = true

    // looping layers
    @State private var bgShift = false
    @State private var eggRock = false
    @State private var speckleDrift = false

    // staged entrances
    @State private var eggShown = false
    @State private var logoShown = false
    @State private var exiting = false

    // coordinator
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    var body: some View {
        ZStack {
            // Layer 1 — drifting beige gradient
            LinearGradient(
                gradient: Gradient(colors: [QK.bg, QK.primaryGlow.opacity(0.35), QK.bgSecondary]),
                startPoint: bgShift ? .topLeading : .bottomLeading,
                endPoint: bgShift ? .bottomTrailing : .topTrailing)
                .ignoresSafeArea()

            // Layer 1b — drifting speckles
            ForEach(0..<18, id: \.self) { i in
                Circle()
                    .fill(QK.quailBrown.opacity(0.12))
                    .frame(width: CGFloat(3 + i % 4), height: CGFloat(3 + i % 4))
                    .offset(x: CGFloat((i * 37) % 320) - 160,
                            y: (speckleDrift ? -1 : 1) * CGFloat(120 + (i * 23) % 260))
            }

            VStack(spacing: 22) {
                // Layer 2 — rocking egg + quail
                ZStack {
                    Circle()
                        .fill(QK.amberGlow)
                        .frame(width: 220, height: 220)
                        .blur(radius: 24)
                        .scaleEffect(eggShown ? 1 : 0.4)

                    HStack(spacing: -6) {
                        SpeckledEgg(size: 130)
                            .rotationEffect(.degrees(eggRock ? 7 : -7), anchor: .bottom)
                            .scaleEffect(exiting ? 2.4 : (eggShown ? 1 : 0.2))
                            .opacity(exiting ? 0 : 1)
                        QuailMark(size: 64)
                            .offset(y: 26)
                            .opacity(eggShown ? 1 : 0)
                            .scaleEffect(eggShown ? 1 : 0.3)
                    }
                }
                .frame(height: 200)

                // Layer 3 — title + tagline
                VStack(spacing: 8) {
                    Text("Quail Keep")
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                        .foregroundColor(QK.textMain)
                    Text("Small birds, fast results.")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(QK.textSecond)
                }
                .opacity(logoShown ? (exiting ? 0 : 1) : 0)
                .offset(y: logoShown ? 0 : 18)
            }
            .padding()
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    private func start() {
        isVisible = true
        // looping layers (started once)
        withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { bgShift = true }
        withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { eggRock = true }
        withAnimation(.linear(duration: 7).repeatForever(autoreverses: true)) { speckleDrift = true }

        // single coordinator timer drives the staged sequence
        elapsed = 0
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            elapsed += 0.1
            if elapsed >= 0.6 && !eggShown {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { eggShown = true }
            }
            if elapsed >= 1.4 && !logoShown {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { logoShown = true }
            }
            if elapsed >= 2.6 && !exiting {
                withAnimation(.easeIn(duration: 0.45)) { exiting = true }
            }
            if elapsed >= 3.1 {
                timer?.invalidate(); timer = nil
                isActive = false
            }
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        // reset all animation state to initial so nothing leaks into the app
        bgShift = false; eggRock = false; speckleDrift = false
        eggShown = false; logoShown = false; exiting = false; elapsed = 0
    }
}
