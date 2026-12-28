import UIKit
import SwiftUI
import UniformTypeIdentifiers

@objc(ShareViewController)
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        Task { @MainActor in
            let (initialTitle, initialNotes) = await extractSharedContent()
            let root = ShareComposerView(
                initialTitle: initialTitle,
                initialNotes: initialNotes,
                onDismiss: { [weak self] in
                    self?.extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
                }
            )
            let host = UIHostingController(rootView: root)
            addChild(host)
            host.view.translatesAutoresizingMaskIntoConstraints = false
            host.view.backgroundColor = .clear
            view.addSubview(host.view)
            NSLayoutConstraint.activate([
                host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                host.view.topAnchor.constraint(equalTo: view.topAnchor),
                host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
            ])
            host.didMove(toParent: self)
        }
    }

    private func extractSharedContent() async -> (String, String) {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else { return ("", "") }
        var foundURL: String?
        var foundText: String?

        for item in items {
            if let attr = item.attributedContentText?.string, !attr.isEmpty, foundText == nil {
                foundText = attr
            }
            for provider in item.attachments ?? [] {
                if foundURL == nil && provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    if let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL {
                        foundURL = url.absoluteString
                    }
                } else if foundText == nil && provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    if let text = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String {
                        foundText = text
                    }
                }
            }
        }

        if let text = foundText, let url = foundURL, !text.contains(url) {
            return (text.trimmingCharacters(in: .whitespacesAndNewlines), url)
        }
        if let url = foundURL {
            return (url, "")
        }
        return (foundText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "", "")
    }
}

private struct ShareComposerView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var title: String
    @State private var notes: String
    @State private var scheduleToday: Bool = true
    @State private var isSaving: Bool = false
    @State private var statusText: String?
    let onDismiss: () -> Void

    init(initialTitle: String, initialNotes: String, onDismiss: @escaping () -> Void) {
        _title = State(initialValue: initialTitle)
        _notes = State(initialValue: initialNotes)
        self.onDismiss = onDismiss
    }

    private var palette: CraftPalette {
        CraftPalette(isDark: colorScheme == .dark)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Task title…", text: $title, axis: .vertical)
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundStyle(palette.ink)

                TextEditor(text: $notes)
                    .font(.system(size: 14))
                    .foregroundStyle(palette.ink2)
                    .scrollContentBackground(.hidden)
                    .frame(height: 90)
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(palette.sheet)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(palette.hairline, lineWidth: 0.75)
                            )
                    )

                HStack(spacing: 8) {
                    Button {
                        scheduleToday.toggle()
                    } label: {
                        Text(scheduleToday ? "Today" : "Someday")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(scheduleToday ? palette.todayBlue : palette.ink2)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(scheduleToday ? palette.todayBlue.opacity(0.14) : palette.pillBg))
                    }
                    .buttonStyle(.plain)

                    Text("Inbox")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.ink3)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(palette.pillBg))

                    Spacer()

                    if let statusText {
                        Text(statusText)
                            .font(.system(size: 12))
                            .foregroundStyle(palette.ink3)
                    }
                }

                Spacer()
            }
            .padding(20)
            .background(palette.sheetPure.ignoresSafeArea())
            .navigationTitle("Add to Otis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onDismiss)
                        .foregroundStyle(palette.ink3)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        saveTask()
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Add")
                                .fontWeight(.semibold)
                                .foregroundStyle(palette.todayBlue)
                        }
                    }
                    .disabled(isSaving || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func saveTask() {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        isSaving = true
        let dueDate = scheduleToday ? OTDateHelper.todayYMD : nil
        let desc = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        Task {
            let serverURL = KeychainService.serverURL
            let token = KeychainService.loadToken() ?? ""
            if !serverURL.isEmpty && !token.isEmpty {
                let client = OpenTodoClient(baseURL: serverURL, token: token)
                do {
                    _ = try await client.createTask(
                        title: cleaned,
                        description: desc,
                        dueDate: dueDate
                    )
                    onDismiss()
                    return
                } catch {
                    // Fall through to offline outbox queue
                }
            }

            OfflineOutbox.enqueue(.createTask(
                tempId: "temp-\(UUID().uuidString)",
                title: cleaned,
                description: desc,
                projectId: nil,
                parentId: nil,
                dueDate: dueDate,
                priority: 4,
                labels: []
            ))
            statusText = "Queued for sync"
            try? await Task.sleep(for: .milliseconds(400))
            onDismiss()
        }
    }
}
