//
//  MainTabView.swift
//  QuailKeep
//
//  Custom themed tab bar hosting the five primary tabs.
//

import SwiftUI

struct MainTabView: View {
    @State private var tab = 0

    private let items: [(icon: String, label: String)] = [
        ("square.grid.2x2.fill", "Board"),
        ("arrow.triangle.2.circlepath", "Cycle"),
        ("timer", "Incubate"),
        ("chart.bar.fill", "Reports"),
        ("gearshape.fill", "Settings")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            QK.bg.ignoresSafeArea()

            Group {
                switch tab {
                case 0: QuailBoardView()
                case 1: FastCycleView()
                case 2: IncubationView()
                case 3: ReportsView()
                default: SettingsView()
                }
            }

            tabBar
        }
    }

    private var tabBar: some View {
        HStack {
            ForEach(0..<items.count, id: \.self) { i in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { tab = i }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: items[i].icon)
                            .font(.system(size: 18, weight: .semibold))
                            .scaleEffect(tab == i ? 1.12 : 1)
                        Text(items[i].label)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(tab == i ? QK.primaryActive : QK.textMuted)
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(QKPressStyle())
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .padding(.horizontal, 8)
        .background(
            QK.card
                .overlay(Rectangle().fill(QK.border).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

/// Shared screen scaffold: themed background + scrollable content with room for the tab bar.
struct QKScreen<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) { content }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 96)   // clear the floating tab bar
            }
        }
    }
}
