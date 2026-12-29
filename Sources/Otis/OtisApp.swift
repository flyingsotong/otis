import SwiftUI
import AppKit

@main
struct OtisApp: App {
    @State private var store = TodoStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .preferredColorScheme(store.appearanceMode.colorScheme)
                .frame(minWidth: 860, minHeight: 560)
                .background(WindowAccessor())
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        .defaultSize(width: 1180, height: 760)
        .commands {
            CommandGroup(after: .newItem) {
                Button("New Task") {
                    store.quickAddGroupId = store.groupedSections.first?.id ?? "inbox"
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("New Project…") {
                    store.showNewProjectSheet = true
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            }

            CommandGroup(after: .toolbar) {
                Button("Search Tasks") {
                    store.isSearchExpanded = true
                }
                .keyboardShortcut("k", modifiers: .command)

                Button("Sync Now") {
                    Task { await store.syncNow() }
                }
                .keyboardShortcut("r", modifiers: .command)

                Divider()

                Button("Server Connection…") {
                    store.showConnectionSheet = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }

            CommandGroup(replacing: .help) {
                Button("Send Feedback (alan@fractals.sg)…") {
                    FractalsFeedback.openMail()
                }
            }
        }
    }
}

/// Ensures the macOS window titlebar blends seamlessly into Craft's #EFEFF1 / #1E1E20 frame.
private struct WindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
            window.isOpaque = false
            window.backgroundColor = .clear
            window.styleMask.insert(.fullSizeContentView)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
