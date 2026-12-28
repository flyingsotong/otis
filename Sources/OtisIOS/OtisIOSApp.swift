import SwiftUI

@main
struct OtisIOSApp: App {
    @State private var store = TodoStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            IOSContentView(store: store)
                .preferredColorScheme(store.appearanceMode.colorScheme)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        store.handleSceneBecameActive()
                    }
                }
                .onOpenURL { url in
                    handleDeepLink(url)
                }
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "otis" else { return }
        switch url.host {
        case "today":
            store.destination = .tasks
            store.activeFilter = .today
        case "task":
            let id = url.pathComponents.dropFirst().first
            if let id, !id.isEmpty {
                store.selectedTaskId = id
            }
        default:
            break
        }
    }
}
