//
//  PlayerTile.swift
//  MTGLifeCounter
//
//  Created by Sachin Agrawal on 9/8/26.
//

// Show one player's panel, tap a half to change the total and hold to repeat

import SwiftUI

struct PlayerTile: View {
    @EnvironmentObject var g: Game
    @Environment(\.chromeScale) private var scale
    let index: Int
    let seat: Seat

    @State private var onCounter = false
    @State private var revert: Task<Void, Never>?

    private var player: Player { g.data.players[index] }
    private var ink: Color { Palette.ink(player.color) }

    var body: some View {
        GeometryReader { geo in
            let turned = abs(seat.rot) == 90
            let w = turned ? geo.size.height : geo.size.width
            let h = turned ? geo.size.width : geo.size.height
            face(w, h)
                .frame(width: w, height: h)
                .rotationEffect(.degrees(seat.rot))
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(Palette.at(player.color))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .saturation(player.life <= 0 ? 0.25 : 1)
        .padding(5)
    }

    private func face(_ w: CGFloat, _ h: CGFloat) -> some View {
        let big = min(w * 0.42, h * 0.36)   /// size the life total to fit either dimension
        let unit = min(w, h)
        return ZStack {
            HStack(spacing: 0) {
                TapZone(tint: ink, step: { tap(-1, fingers: $0) },
                        hold: { apply(-1, g.data.holdStep) })
                TapZone(tint: ink, step: { tap(1, fingers: $0) },
                        hold: { apply(1, g.data.holdStep) })
            }

            VStack(spacing: -big * 0.08) {
                Text(player.label(index))
                    .font(.system(size: min(24 * scale, unit * 0.11), weight: .semibold, design: .rounded))
                    .opacity(0.85)
                HStack(spacing: big * 0.08) {
                    if onCounter {
                        Image(systemName: g.data.kind.symbol).font(.system(size: big * 0.4))
                    }
                    Text("\(onCounter ? player.counter : player.life)")
                        .font(.system(size: big, weight: .bold, design: .rounded))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            }
            .foregroundStyle(ink)
            .allowsHitTesting(false)
        }
        .overlay(alignment: .bottomLeading) { corner("minus", unit) }
        .overlay(alignment: .bottomTrailing) { corner("plus", unit) }
        .overlay(alignment: .bottom) { if g.data.secondary { badge(unit) } }
        .overlay(alignment: .topTrailing) { die(unit) }
    }

    private func corner(_ name: String, _ unit: CGFloat) -> some View {
        Image(systemName: name)
            .font(.system(size: min(20 * scale, unit * 0.1), weight: .bold))
            .foregroundStyle(ink.opacity(0.55))
            .padding(min(16 * scale, unit * 0.07))
            .allowsHitTesting(false)
    }

    // MARK: Secondary Counter

    private func badge(_ unit: CGFloat) -> some View {
        Button {
            withAnimation(.spring(duration: 0.2)) { onCounter.toggle() }
            revert?.cancel()
            if onCounter { scheduleRevert() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: g.data.kind.symbol)
                Text("\(player.counter)")
            }
            .font(.system(size: min(19 * scale, unit * 0.095), weight: .bold, design: .rounded))
            .foregroundStyle(ink)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(ink.opacity(onCounter ? 0.35 : 0.16), in: Capsule())
        }
        .buttonStyle(.plain)
        .padding(.bottom, min(14 * scale, unit * 0.06))
    }

    private func scheduleRevert() {
        revert = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            if !Task.isCancelled { withAnimation { onCounter = false } }
        }
    }

    // MARK: Dice

    @ViewBuilder private func die(_ unit: CGFloat) -> some View {
        if let value = g.rolls[player.id] {
            DieBadge(sides: g.rollSides, text: Dice.face(value, sides: g.rollSides),
                     size: min(unit * 0.34, 100 * scale), solid: true)
                .shadow(radius: 6)
                .rotationEffect(.degrees(g.rolling ? (value.isMultiple(of: 2) ? 11 : -11) : 0))
                .scaleEffect(g.rolling ? 1.06 : 1)
                .animation(.snappy(duration: 0.1), value: value)
                .animation(.bouncy(duration: 0.35), value: g.rolling)
                .padding(min(14 * scale, unit * 0.06))
                .onTapGesture { withAnimation { g.rolls = [:] } }   /// tap a die to put them away
                .transition(.scale.combined(with: .opacity))
        }
    }

    // Move you by the tap and your opponent the other way on a two finger tap
    private func tap(_ sign: Int, fingers: Int) {
        apply(sign)
        guard fingers >= 2, !onCounter, g.data.twoFinger, g.layout.count == 2 else { return }
        g.bump(1 - index, life: true, -sign)
    }

    private func apply(_ sign: Int, _ step: Int = 1) {
        g.bump(index, life: !onCounter, sign * step)
        if onCounter { revert?.cancel(); scheduleRevert() }
    }
}

// Show half of a tile, reporting how many fingers took part in a tap
private struct TapZone: View {
    let tint: Color
    let step: (Int) -> Void
    let hold: () -> Void

    @State private var down = false

    var body: some View {
        Rectangle()
            .fill(tint.opacity(down ? 0.12 : 0.001))
            .overlay {
                PressZone(step: step, hold: hold) { pressing in
                    withAnimation(.easeOut(duration: 0.12)) { down = pressing }
                }
            }
    }
}

private struct PressZone: UIViewRepresentable {
    var step: (Int) -> Void
    var hold: () -> Void
    var pressing: (Bool) -> Void

    func makeUIView(context: Context) -> PressView {
        let view = PressView()
        view.isMultipleTouchEnabled = true
        return view
    }

    func updateUIView(_ view: PressView, context: Context) {
        view.step = step
        view.hold = hold
        view.pressing = pressing
    }
}

// Handle touches directly so a second finger can never cancel a tap
private final class PressView: UIView {
    var step: ((Int) -> Void)?
    var hold: (() -> Void)?
    var pressing: ((Bool) -> Void)?

    private var timer: Timer?
    private var repeated = false
    private var down = 0
    private var most = 0

    deinit { timer?.invalidate() }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        down += touches.count
        most = max(most, down)
        guard down == touches.count else { return }   /// track the first finger of the press
        repeated = false
        pressing?(true)
        timer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            guard let self else { return }
            repeated = true
            hold?()
            timer = Timer.scheduledTimer(withTimeInterval: 0.13, repeats: true) { [weak self] _ in
                self?.hold?()
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        down -= touches.count
        guard down <= 0 else { return }
        finish(tapped: !repeated)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        down -= touches.count
        guard down <= 0 else { return }
        finish(tapped: false)
    }

    private func finish(tapped: Bool) {
        timer?.invalidate()
        timer = nil
        pressing?(false)
        if tapped { step?(most) }
        down = 0
        most = 0
    }
}
