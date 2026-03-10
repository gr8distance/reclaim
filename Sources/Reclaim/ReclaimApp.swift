import SwiftUI

@main
struct ReclaimApp: App {
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .frame(minWidth: 480, minHeight: 520)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 480, height: 560)
    }
}
