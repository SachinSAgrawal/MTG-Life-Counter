//
//  Model.swift
//  MTGLifeCounter
//
//  Created by Sachin Agrawal on 9/9/26.
//

// Hold game state, seating layouts, counters, history, and persistence

import SwiftUI

// MARK: Appearance

enum Palette {
    static let colors: [Color] = [
        Color(red: 0.89, green: 0.15, blue: 0.21), /// red
        Color(red: 0.97, green: 0.51, blue: 0.11), /// orange
        Color(red: 0.98, green: 0.78, blue: 0.09), /// yellow
        Color(red: 0.13, green: 0.68, blue: 0.33), /// green
        Color(red: 0.06, green: 0.71, blue: 0.68), /// teal
        Color(red: 0.09, green: 0.45, blue: 0.95), /// blue
        Color(red: 0.53, green: 0.25, blue: 0.91), /// purple
        Color(red: 0.90, green: 0.19, blue: 0.60), /// pink
    ]
    static func at(_ i: Int) -> Color { colors[min(max(i, 0), colors.count - 1)] }

    // Use dark ink on yellow so the number stays legible
    static func ink(_ i: Int) -> Color { i == 2 ? .black : .white }
}

// MARK: Chrome Scale

// Grow the chrome with the short edge so it stays proportional in bigger windows
enum Chrome {
    private static let phone: CGFloat = 390

    static func scale(for size: CGSize) -> CGFloat {
        max(1, sqrt(min(size.width, size.height) / phone))
    }
}

private struct ChromeScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

extension EnvironmentValues {
    var chromeScale: CGFloat {
        get { self[ChromeScaleKey.self] }
        set { self[ChromeScaleKey.self] = newValue }
    }
}

// MARK: Secondary Counter

enum CounterKind: String, CaseIterable, Codable, Identifiable {
    case commander, poison, energy, wins, experience, storm

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .commander: "shield.lefthalf.filled"
        case .poison: "drop.triangle.fill"
        case .energy: "bolt.fill"
        case .wins: "trophy.fill"
        case .experience: "crown.fill"
        case .storm: "tornado"
        }
    }
}

// MARK: Seating

// Place a seat in unit space with the rotation that makes it read right side up
struct Seat: Hashable {
    var x, y, w, h: CGFloat
    var rot: Double

    init(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ rot: Double) {
        (self.x, self.y, self.w, self.h, self.rot) = (x, y, w, h, rot)
    }

    // Compute the screen frame for this seat, leaving room for the control bar
    func frame(in size: CGSize, bar: CGFloat, middle: Bool) -> CGRect {
        let span = size.height - bar
        let top = y * span + (middle && y >= 0.5 ? bar : 0)
        let bottom = (y + h) * span + (middle && y + h > 0.5 ? bar : 0)
        return CGRect(x: x * size.width, y: top, width: w * size.width, height: bottom - top)
    }

}

struct BoardLayout: Identifiable, Hashable {
    let id: String
    let seats: [Seat]
    var count: Int { seats.count }

    // Allow a middle bar only when no seat spans the center
    var middleBar: Bool { !seats.contains { $0.y < 0.5 && $0.y + $0.h > 0.5 } }

    static let all: [BoardLayout] = [
        BoardLayout(id: "1", seats: [Seat(0, 0, 1, 1, 0)]),
        BoardLayout(id: "2", seats: [Seat(0, 0, 1, 0.5, 180), Seat(0, 0.5, 1, 0.5, 0)]),
        BoardLayout(id: "3", seats: [Seat(0, 0, 0.5, 0.5, 180), Seat(0.5, 0, 0.5, 0.5, 180), Seat(0, 0.5, 1, 0.5, 0)]),
        BoardLayout(id: "4", seats: [Seat(0, 0, 0.5, 0.5, 180), Seat(0.5, 0, 0.5, 0.5, 180), Seat(0, 0.5, 0.5, 0.5, 0), Seat(0.5, 0.5, 0.5, 0.5, 0)]),
    ]
    static func named(_ id: String) -> BoardLayout { all.first { $0.id == id } ?? all[1] }
}

// MARK: Stored State

struct Player: Identifiable, Codable, Hashable {
    var id = UUID()
    var name = ""
    var color: Int
    var life: Int
    var counter = 0

    func label(_ seat: Int) -> String { name.isEmpty ? "Player \(seat + 1)" : name }
}

struct HistoryEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var player: UUID
    var life: Bool
    var delta: Int
    var value: Int
}

struct GameData: Codable {
    var players = [5, 0, 3, 2].map { Player(color: $0, life: 20) }
    var layout = "2"
    var startLife = 20
    var secondary = true
    var kind = CounterKind.commander
    var resetCounters = true
    var black = true
    var statusBar = true
    var holdStep = 1
    var twoFinger = false
    var skipTies = true
    var customDie = 100
    var history: [HistoryEntry] = []
    var start = Date()
    var pausedAt: Date?
}

// MARK: Game

@MainActor final class Game: ObservableObject {
    static let shared = Game()

    enum Sheet: String, Identifiable { case settings, history
        var id: String { rawValue }
    }

    @Published var data: GameData { didSet { save() } }
    @Published var sheet: Sheet?
    @Published var rolls: [UUID: Int] = [:]
    @Published var rollSides = 0
    @Published var rolling = false

    private static let key = "mtg.game"

    init() {
        let raw = UserDefaults.standard.data(forKey: Self.key)
        data = raw.flatMap { try? JSONDecoder().decode(GameData.self, from: $0) } ?? GameData()
    }

    private func save() {
        if let raw = try? JSONEncoder().encode(data) { UserDefaults.standard.set(raw, forKey: Self.key) }
    }

    var layout: BoardLayout { .named(data.layout) }
    var seated: [Int] { Array(0..<layout.count) }

    // Apply a change and record it, coalescing rapid taps into one entry
    func bump(_ i: Int, life: Bool, _ delta: Int) {
        guard data.players.indices.contains(i) else { return }
        let old = life ? data.players[i].life : data.players[i].counter
        let new = life ? old + delta : max(0, old + delta)
        guard new != old else { return }
        if life { data.players[i].life = new } else { data.players[i].counter = new }

        let id = data.players[i].id
        if var last = data.history.last, last.player == id, last.life == life,
           Date().timeIntervalSince(last.date) < 2.5 {
            last.delta += new - old
            last.value = new
            last.date = Date()
            if last.delta == 0 { data.history.removeLast() } else { data.history[data.history.count - 1] = last }
        } else {
            data.history.append(HistoryEntry(player: id, life: life, delta: new - old, value: new))
            if data.history.count > 300 { data.history.removeFirst(data.history.count - 300) }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    // Undo the effect of an entry so mistakes can be corrected
    func remove(_ e: HistoryEntry) {
        if let i = data.players.firstIndex(where: { $0.id == e.player }) {
            if e.life { data.players[i].life -= e.delta } else { data.players[i].counter = max(0, data.players[i].counter - e.delta) }
        }
        data.history.removeAll { $0.id == e.id }
    }

    func newGame() {
        resetLife()
        if data.resetCounters { clearCounters() }
        data.history.removeAll()
        resetClock()
        data.pausedAt = nil
        rolls = [:]
    }

    func resetLife() {
        for i in data.players.indices { data.players[i].life = data.startLife }
    }

    func clearCounters() {
        for i in data.players.indices { data.players[i].counter = 0 }
    }

    // MARK: Clock

    var elapsed: TimeInterval { (data.pausedAt ?? Date()).timeIntervalSince(data.start) }

    func toggleClock() {
        if let paused = data.pausedAt {
            data.start += Date().timeIntervalSince(paused)
            data.pausedAt = nil
        } else {
            data.pausedAt = Date()
        }
    }

    func resetClock() {
        data.start = Date()
        if data.pausedAt != nil { data.pausedAt = Date() }
    }

    // Roll one die per seated player, scrambling the faces before they settle
    func roll(_ sides: Int) async {
        guard sides > 1, !rolling else { return }
        let ids = seated.map { data.players[$0].id }
        rollSides = sides
        rolling = true
        for _ in 0..<12 {
            for id in ids { rolls[id] = Int.random(in: 1...sides) }
            try? await Task.sleep(nanoseconds: 55_000_000)
        }
        var final: [UUID: Int] = [:]
        var tries = 0
        repeat {
            for id in ids { final[id] = Int.random(in: 1...sides) }
            tries += 1
        } while data.skipTies && ids.count > 1 && tries < 40 && tied(final)
        rolls = final
        rolling = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func tied(_ r: [UUID: Int]) -> Bool {
        guard let top = r.values.max() else { return false }
        return r.values.filter { $0 == top }.count > 1
    }
}

// MARK: Dice

enum Dice {
    static let standard = [4, 6, 8, 10, 12, 20]

    // Return the corner count and rotation for a die, or nil to draw a square
    static func form(_ sides: Int) -> (corners: Int, turn: Double)? {
        switch sides {
        case 4: (3, 0)
        case 6: (4, 45)
        case 8: (4, 0)
        case 10: (5, 180)
        case 12: (5, 0)
        case 20: (6, 0)
        default: nil
        }
    }

    static func shape(_ sides: Int, custom: Bool = false) -> AnyShape {
        if sides == 2 && !custom { return AnyShape(Circle()) }
        guard !custom, let f = form(sides) else { return AnyShape(Rectangle()) }
        return AnyShape(Polygon(sides: f.corners, turn: f.turn))
    }

    // Lean the numbers toward the polygon's mass so they don't read as too high
    static func lean(_ sides: Int, custom: Bool = false) -> CGFloat {
        guard !custom, let f = form(sides) else { return 0 }
        let ys = (0..<f.corners).map {
            sin(Double($0) / Double(f.corners) * 2 * .pi - .pi / 2 + f.turn / 180 * .pi)
        }
        return CGFloat(-(ys.min()! + ys.max()!) / 2) * 0.4
    }

    static func face(_ value: Int, sides: Int) -> String {
        sides == 2 ? (value == 1 ? "H" : "T") : "\(value)"
    }
}

// Draw a die as an outline in the bag or a solid face on a tile
struct DieBadge: View {
    let sides: Int
    let text: String
    let size: CGFloat
    var custom = false
    var solid = false
    var facets = false

    var body: some View {
        let shape = Dice.shape(sides, custom: custom)
        let line: Color = solid ? .black.opacity(0.2) : .white
        return ZStack {
            if solid { shape.fill(.white) }
            shape.stroke(line, lineWidth: 2.5)
            if sides == 2 { Circle().stroke(line, lineWidth: 1.5).padding(size * 0.15) }
            if facets, let f = Dice.form(sides) {
                Facets(sides: f.corners, turn: f.turn).stroke(line, lineWidth: 1.5)
            }
            Text(text)
                .font(.system(size: size * 0.3, weight: .heavy, design: .rounded))
                .foregroundStyle(solid ? .black : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.35)
                .padding(.horizontal, size * 0.2)
                .offset(y: size * Dice.lean(sides, custom: custom))
        }
        .frame(width: size, height: size)
    }
}

// Return the corners of a regular polygon recentered in its box
private func corners(_ n: Int, turn: Double, in r: CGRect) -> (points: [CGPoint], center: CGPoint) {
    let n = max(3, n)
    let radius = min(r.width, r.height) / 2
    let angles = (0..<n).map { Double($0) / Double(n) * 2 * .pi - .pi / 2 + turn / 180 * .pi }
    let ys = angles.map(sin)
    let shift = -(ys.min()! + ys.max()!) / 2 * radius
    let points = angles.map { CGPoint(x: r.midX + radius * cos($0), y: r.midY + radius * sin($0) + shift) }
    return (points, CGPoint(x: r.midX, y: r.midY + shift))
}

struct Polygon: Shape {
    var sides: Int
    var turn: Double = 0

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addLines(corners(sides, turn: turn, in: r).points)
        p.closeSubpath()
        return p
    }
}

// Draw lines from every corner to the middle like a polyhedral die's faces
struct Facets: Shape {
    var sides: Int
    var turn: Double = 0

    func path(in r: CGRect) -> Path {
        let (points, center) = corners(sides, turn: turn, in: r)
        var p = Path()
        for point in points {
            p.move(to: point)
            p.addLine(to: center)
        }
        return p
    }
}
