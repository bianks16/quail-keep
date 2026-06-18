//
//  ContentView.swift
//  QuailKeep
//
//  Root flow coordinator: Splash → Onboarding (first launch) → Main App.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var settings: AppSettings
    @State private var showSplash = true

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()

            if showSplash {
                LaunchView(isActive: $showSplash)
                    .transition(.opacity)
            } else if !settings.hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: showSplash)
        .animation(.easeInOut(duration: 0.4), value: settings.hasCompletedOnboarding)
    }
}
