// TetrisApp.swift — app entry point.

import SwiftUI

@main
struct TetrisApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(nil) // respects the device light/dark theme
        }
    }
}
