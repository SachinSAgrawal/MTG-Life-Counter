//
//  MTGLifeCounterApp.swift
//  MTGLifeCounter
//
//  Created by Sachin Agrawal on 6/22/24.
//

import SwiftUI

@main
struct MTGLifeCounterApp: App {
    @StateObject private var game = Game.shared

    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(game)
        }
    }
}
