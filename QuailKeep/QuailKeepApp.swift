//
//  QuailKeepApp.swift
//  QuailKeep
//
//  Entry point. Wires app-wide state and applies the live theme.
//

import SwiftUI

@main
struct QuailKeepApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var store = QuailStore()
    @StateObject private var notifier = NotificationManager.shared

    init() {
        // Themed navigation + list backgrounds (UIKit appearance for iOS 14).
        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UITableView.appearance().backgroundColor = .clear
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(store)
                .environmentObject(notifier)
                .preferredColorScheme(settings.themeMode.colorScheme)
                .onAppear {
                    store.settings = settings
                    notifier.refreshAuthStatus()
                }
        }
    }
}
