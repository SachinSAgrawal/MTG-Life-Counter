//
//  Intents.swift
//  MTGLifeCounter
//
//  Created by Sachin Agrawal on 9/8/26.
//

// Define Siri shortcuts for rolling, new games, counters, and history

import AppIntents

struct RollDiceIntent: AppIntent {
    static var title: LocalizedStringResource = "Roll the Dice"
    static var openAppWhenRun = true

    @MainActor func perform() async throws -> some IntentResult {
        await Game.shared.roll(20)
        return .result()
    }
}

struct NewGameIntent: AppIntent {
    static var title: LocalizedStringResource = "Start a New Game"
    static var openAppWhenRun = true

    @MainActor func perform() async throws -> some IntentResult {
        Game.shared.newGame()
        return .result()
    }
}

struct ResetCountersIntent: AppIntent {
    static var title: LocalizedStringResource = "Reset the Counters"
    static var openAppWhenRun = true

    @MainActor func perform() async throws -> some IntentResult {
        Game.shared.clearCounters()
        return .result()
    }
}

struct ShowHistoryIntent: AppIntent {
    static var title: LocalizedStringResource = "Show the History"
    static var openAppWhenRun = true

    @MainActor func perform() async throws -> some IntentResult {
        Game.shared.sheet = .history
        return .result()
    }
}

struct MTGShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: RollDiceIntent(),
                    phrases: ["Roll the dice in \(.applicationName)"],
                    shortTitle: "Roll the Dice", systemImageName: "dice.fill")
        AppShortcut(intent: NewGameIntent(),
                    phrases: ["Start a new game in \(.applicationName)"],
                    shortTitle: "New Game", systemImageName: "arrow.counterclockwise")
        AppShortcut(intent: ResetCountersIntent(),
                    phrases: ["Reset the counters in \(.applicationName)"],
                    shortTitle: "Reset Counters", systemImageName: "0.circle")
        AppShortcut(intent: ShowHistoryIntent(),
                    phrases: ["Show the history in \(.applicationName)"],
                    shortTitle: "Show History", systemImageName: "book.fill")
    }
}
