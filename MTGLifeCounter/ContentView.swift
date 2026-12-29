//
//  ContentView.swift
//  MTGLifeCounter
//
//  Created by Sachin Agrawal on 6/22/24.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var g: Game
    @Environment(\.colorScheme) private var scheme
    @State private var bag = false
    @State private var confirmNew = false

    // Set the bar height for a phone, larger windows scale it up
    private let bar: CGFloat = 46

    var body: some View {
        // Measure the window so the dice bag scales by the same factor as the board
        GeometryReader { window in
            let scale = Chrome.scale(for: window.size)
            let strip = SideStrip(window)
            ZStack {
                (g.data.black || scheme == .dark ? Color.black : Color(.systemGray6)).ignoresSafeArea()

                GeometryReader { geo in
                    // Give the board the bar's space when the controls sit beside it
                    let bar = strip == nil ? self.bar * scale : 0
                    let seats = g.layout.seats
                    let middle = g.layout.middleBar
                    ForEach(seats.indices, id: \.self) { i in
                        let f = seats[i].frame(in: geo.size, bar: bar, middle: middle)
                        PlayerTile(index: i, seat: seats[i])
                            .frame(width: f.width, height: f.height)
                            .position(x: f.midX, y: f.midY)
                    }
                    if strip == nil {
                        ControlBar(bag: $bag, confirmNew: $confirmNew)
                            .frame(width: geo.size.width, height: bar)
                            .position(x: geo.size.width / 2,
                                      y: middle ? geo.size.height / 2 : geo.size.height - bar / 2)
                    }
                }
                .padding(4)

                if let strip {
                    ControlBar(vertical: true, bag: $bag, confirmNew: $confirmNew)
                        .frame(width: strip.width, height: window.size.height - strip.top)
                        .position(x: strip.midX, y: (window.size.height + strip.top) / 2)
                }

                if bag { DiceBag(show: $bag) }
            }
            .environment(\.chromeScale, scale)
        }
        .statusBarHidden(!g.data.statusBar)
        .animation(.snappy, value: g.data.layout)
        .animation(.easeInOut(duration: 0.2), value: bag)
        .sheet(item: $g.sheet) { sheet in
            switch sheet {
            case .settings: SettingsView()
            case .history: HistoryView()
            }
        }
        .confirmationDialog("Reset", isPresented: $confirmNew, titleVisibility: .visible) {
            Button("New Game") { g.newGame() }
            Button("Reset Life") { g.resetLife() }
            if g.data.secondary { Button("Reset Counters") { g.clearCounters() } }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
    }
}

// MARK: Side Strip

// Find the strip beside the board where iPhone Duo shows the time and Wi-Fi
private struct SideStrip {
    let midX: CGFloat
    let width: CGFloat = 60
    let top: CGFloat

    init?(_ window: GeometryProxy) {
        // Skip phones in landscape, which inset both sides
        let insets = window.safeAreaInsets
        guard #available(iOS 27.1, *), (insets.leading > 0) != (insets.trailing > 0) else { return nil }

        // Center on the status icons, which sit 48 points in from the edge
        midX = insets.trailing > 0 ? window.size.width + insets.trailing - 48 : 48 - insets.leading
        top = window.reservedRegions(kind: .occlusion)
            .filter { $0.frame.midX < 0 || $0.frame.midX > window.size.width }
            .map(\.frame.maxY).max() ?? 0
    }
}

// MARK: Control Bar

struct ControlBar: View {
    @EnvironmentObject var g: Game
    @Environment(\.chromeScale) private var scale
    var vertical = false
    @Binding var bag: Bool
    @Binding var confirmNew: Bool

    var body: some View {
        let stack = vertical ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        stack {
            button("gearshape.fill") { g.sheet = .settings }
            button("dice.fill") { bag = true }
            button("arrow.counterclockwise") { confirmNew = true }
            clock
            button("book.fill") { g.sheet = .history }
        }
        .foregroundStyle(g.data.black ? Color.white : Color.primary)
    }

    private func button(_ name: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 19 * scale, weight: .semibold))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var clock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let t = Int(max(0, g.elapsed))
            Text(String(format: "%d:%02d", t / 60, t % 60))
                .font(.system(size: 15 * scale, weight: .semibold, design: .rounded).monospacedDigit())
                .opacity(g.data.pausedAt == nil ? 1 : 0.4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { g.toggleClock() }
                .onLongPressGesture { g.resetClock() }
        }
    }
}

// MARK: Dice Bag

struct DiceBag: View {
    @EnvironmentObject var g: Game
    @Environment(\.chromeScale) private var scale
    @Binding var show: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea().onTapGesture { show = false }
            VStack(spacing: 20 * scale) {
                VStack(spacing: 2) {
                    Text("Dice & Coin").font(.system(size: 30 * scale, weight: .heavy, design: .rounded))
                    Text("Your digital dice bag").font(.system(size: 15 * scale, design: .rounded)).opacity(0.7)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 18 * scale) {
                    ForEach(Dice.standard, id: \.self) { s in
                        item(sides: s, label: "D\(s)")
                    }
                    item(sides: g.data.customDie, label: "CUSTOM", custom: true)
                    item(sides: 2, label: "COIN")
                }
                .frame(maxWidth: 320 * scale)
                Stepper(value: $g.data.customDie, in: 2...1000) {
                    Text("Custom").font(.system(size: 14 * scale, weight: .medium, design: .rounded))
                }
                .fixedSize()
                Button { show = false } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18 * scale, weight: .bold))
                        .padding(14 * scale)
                        .background(Color.red, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(.white)
            .padding(26 * scale)
            .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 30 * scale, style: .continuous))
            .padding(18)
        }
        .transition(.opacity)
    }

    private func item(sides: Int, label: String, custom: Bool = false) -> some View {
        Button {
            show = false
            Task { await g.roll(sides) }
        } label: {
            VStack(spacing: 6) {
                DieBadge(sides: sides, text: custom ? "\(sides)" : "", size: 58 * scale,
                         custom: custom, facets: !custom && sides != 2)
                Text(label).font(.system(size: 12 * scale, weight: .bold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView().environmentObject(Game.shared)
}
