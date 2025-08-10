//
//  JANAIApp.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//

// Requires: None (App entry point)
import SwiftUI

/// The main entry point of the JanAI application.
/// It instantiates the shared `AppEnvironment` and injects it into the view hierarchy.
@main
struct JanAIApp: App {
    /// Shared application environment containing clients for networking and services.
    @StateObject private var environment = AppEnvironment()
    
    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(environment)
        }
    }
}
