import SwiftUI

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup("数独") {
            SudokuGameView()
        }
        #if os(macOS)
        .defaultSize(width: 520, height: 760)
        #endif
    }
}
