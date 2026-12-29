//
//  SettingsView.swift
//  MTGLifeCounter
//
//  Created by Sachin Agrawal on 9/9/26.
//

// Show look and feel, format, and control options

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var g: Game
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Look & Feel") {
                    ForEach(g.seated, id: \.self) { i in playerRow(i) }
                    LayoutRow()
                    Toggle("Black background", isOn: $g.data.black)
                    Toggle("Show the status bar", isOn: $g.data.statusBar)
                }

                Section("Format") {
                    HStack(spacing: 8) {
                        ForEach([20, 30, 40, 50], id: \.self) { v in
                            Button {
                                g.data.startLife = v
                                if g.data.history.isEmpty { g.newGame() }
                            } label: {
                                Text("\(v)")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .frame(maxWidth: .infinity, minHeight: 34)
                                    .background(g.data.startLife == v ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.12),
                                                in: RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Stepper("Starting life: \(g.data.startLife)", value: $g.data.startLife, in: 1...999)
                    Toggle("Secondary counter", isOn: $g.data.secondary)
                    if g.data.secondary {
                        HStack(spacing: 6) {
                            ForEach(CounterKind.allCases) { kind in
                                Button { g.data.kind = kind } label: {
                                    Image(systemName: kind.symbol)
                                        .font(.system(size: 17))
                                        .frame(maxWidth: .infinity, minHeight: 36)
                                        .background(g.data.kind == kind ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.12),
                                                    in: RoundedRectangle(cornerRadius: 9))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Toggle("Reset when game resets", isOn: $g.data.resetCounters)
                    }
                }

                Section("Controls") {
                    Stepper("Hold changes by \(g.data.holdStep)", value: $g.data.holdStep, in: 1...10)
                    Toggle("Two-finger tap (lifelink)", isOn: $g.data.twoFinger)
                    Toggle("Skip tied dice rolls", isOn: $g.data.skipTies)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Image(systemName: "checkmark") }
                }
            }
        }
    }

    private func playerRow(_ i: Int) -> some View {
        HStack(spacing: 12) {
            Text("\(g.data.players[i].life)")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.ink(g.data.players[i].color))
                .frame(width: 44, height: 44)
                .background(Palette.at(g.data.players[i].color), in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    TextField("Player \(i + 1)", text: $g.data.players[i].name)
                    if !g.data.players[i].name.isEmpty {
                        Button { g.data.players[i].name = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                HStack(spacing: 5) {
                    ForEach(Palette.colors.indices, id: \.self) { c in
                        Palette.at(c)
                            .frame(height: 18)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            .overlay {
                                if g.data.players[i].color == c {
                                    RoundedRectangle(cornerRadius: 4).stroke(.primary, lineWidth: 2)
                                }
                            }
                            .onTapGesture { g.data.players[i].color = c }
                    }
                }
            }
        }
    }
}

// MARK: Layouts

// Show the row of seat arrangements in Settings
struct LayoutRow: View {
    @EnvironmentObject var g: Game

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(BoardLayout.all) { layout in
                    LayoutThumb(layout: layout)
                        .frame(width: 34, height: 48)
                        .overlay {
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(g.layout.id == layout.id ? Color.accentColor : .clear, lineWidth: 2)
                        }
                        .onTapGesture { g.data.layout = layout.id }
                }
            }
            .padding(.vertical, 4)
        }
    }
}

struct LayoutThumb: View {
    let layout: BoardLayout

    var body: some View {
        GeometryReader { geo in
            ForEach(layout.seats.indices, id: \.self) { i in
                let s = layout.seats[i]
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.secondary.opacity(0.35))
                    .overlay {
                        Text("\(i + 1)")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .rotationEffect(.degrees(s.rot))
                    }
                    .frame(width: s.w * geo.size.width - 2, height: s.h * geo.size.height - 2)
                    .position(x: (s.x + s.w / 2) * geo.size.width, y: (s.y + s.h / 2) * geo.size.height)
            }
        }
    }
}
