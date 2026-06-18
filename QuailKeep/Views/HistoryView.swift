//
//  HistoryView.swift
//  QuailKeep
//
//  Activity feed: covey started / eggs logged / feed phase / hatched / sold.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: QuailStore

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    if store.history.isEmpty {
                        QKCard { QKEmptyState(icon: "clock", title: "No activity yet",
                                              message: "Your covey, egg, feed and sale events will show here.") }
                    } else {
                        ForEach(store.history) { event in
                            eventRow(event)
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func eventRow(_ event: HistoryEvent) -> some View {
        let df = DateFormatter(); df.dateStyle = .medium; df.timeStyle = .short
        return HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle().fill(event.kind.color.opacity(0.18)).frame(width: 38, height: 38)
                Image(systemName: event.kind.icon).foregroundColor(event.kind.color).font(.system(size: 15))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title).font(.system(size: 14, weight: .semibold)).foregroundColor(QK.textMain)
                if !event.detail.isEmpty {
                    Text(event.detail).font(.system(size: 12)).foregroundColor(QK.textSecond)
                }
                Text(df.string(from: event.date)).font(.system(size: 11)).foregroundColor(QK.textMuted)
            }
            Spacer()
        }
        .padding(12).background(QK.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(QK.border, lineWidth: 1))
    }
}
