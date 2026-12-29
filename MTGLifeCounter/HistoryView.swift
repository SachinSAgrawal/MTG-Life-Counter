//
//  HistoryView.swift
//  MTGLifeCounter
//
//  Created by Sachin Agrawal on 9/8/26.
//

// Show an editable record of every change, deleting a row undoes it

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var g: Game
    @Environment(\.dismiss) private var dismiss

    private var entries: [HistoryEntry] { g.data.history.reversed() }

    var body: some View {
        NavigationStack {
            List {
                ForEach(entries) { row($0) }
                    .onDelete { $0.map { entries[$0] }.forEach(g.remove) }
                if entries.isEmpty {
                    Text("No changes yet.").foregroundStyle(.secondary)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { EditButton() }
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Image(systemName: "checkmark") }
                }
            }
        }
    }

    private func row(_ e: HistoryEntry) -> some View {
        let seat = g.data.players.firstIndex { $0.id == e.player } ?? 0
        let player = g.data.players[seat]
        return HStack(spacing: 12) {
            Text(e.date, format: .dateTime.hour().minute())
                .font(.system(size: 13, design: .rounded).monospacedDigit())
                .foregroundStyle(.secondary)
            Image(systemName: e.delta > 0 ? "triangle.fill" : "triangle.fill")
                .rotationEffect(.degrees(e.delta > 0 ? 0 : 180))
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
            Text("\(abs(e.delta))")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(player.label(seat)).font(.system(size: 11)).foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    if !e.life { Image(systemName: g.data.kind.symbol).font(.system(size: 11)) }
                    Text("\(e.value)").font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Palette.ink(player.color))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Palette.at(player.color), in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }
}
