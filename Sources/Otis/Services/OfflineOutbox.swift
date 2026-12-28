import Foundation

enum OutboxOperationKind: Codable, Sendable {
    case createTask(
        tempId: String,
        title: String,
        description: String,
        projectId: String?,
        parentId: String?,
        dueDate: String?,
        priority: Int,
        labels: [String]
    )
    case patchTask(id: String, jsonBody: Data)
    case deleteTask(id: String)
    case createProject(name: String)
}

struct OutboxOperation: Codable, Identifiable, Sendable {
    let id: String
    let createdAt: Date
    let kind: OutboxOperationKind

    init(kind: OutboxOperationKind) {
        self.id = UUID().uuidString
        self.createdAt = Date()
        self.kind = kind
    }
}

struct WidgetSnapshotTask: Codable, Identifiable, Sendable {
    let id: String
    let title: String
    let dueLabel: String
    let isOverdue: Bool
    let isToday: Bool
    let projectName: String
    let priority: Int
}

struct WidgetSnapshot: Codable, Sendable {
    let updatedAt: Date
    let todayCount: Int
    let overdueCount: Int
    let tasks: [WidgetSnapshotTask]
}

enum OfflineOutbox {
    private static var outboxURL: URL {
        KeychainService.sharedContainerURL.appendingPathComponent("outbox.json")
    }

    static var widgetSnapshotURL: URL {
        KeychainService.sharedContainerURL.appendingPathComponent("widget-snapshot.json")
    }

    static func load() -> [OutboxOperation] {
        guard let data = try? Data(contentsOf: outboxURL),
              let ops = try? JSONDecoder().decode([OutboxOperation].self, from: data) else {
            return []
        }
        return ops
    }

    static func save(_ ops: [OutboxOperation]) {
        if let data = try? JSONEncoder().encode(ops) {
            try? data.write(to: outboxURL, options: .atomic)
        }
    }

    static func enqueue(_ kind: OutboxOperationKind) {
        var ops = load()
        ops.append(OutboxOperation(kind: kind))
        save(ops)
    }

    /// Replays queued mutations in FIFO order. Returns remaining failed operations.
    static func flush(using client: OpenTodoClient) async -> [OutboxOperation] {
        let pending = load()
        guard !pending.isEmpty else { return [] }

        var remaining: [OutboxOperation] = []
        var idRemap: [String: String] = [:]

        for op in pending {
            do {
                switch op.kind {
                case let .createTask(tempId, title, description, projectId, parentId, dueDate, priority, labels):
                    let resolvedParent = parentId.map { idRemap[$0] ?? $0 }
                    let created = try await client.createTask(
                        title: title,
                        description: description,
                        projectId: projectId,
                        parentId: resolvedParent,
                        dueDate: dueDate,
                        priority: priority,
                        labels: labels
                    )
                    idRemap[tempId] = created.id

                case let .patchTask(id, jsonBody):
                    let targetId = idRemap[id] ?? id
                    if !targetId.hasPrefix("temp-") {
                        _ = try await client.patchTask(id: targetId, jsonBody: jsonBody)
                    }

                case let .deleteTask(id):
                    let targetId = idRemap[id] ?? id
                    if !targetId.hasPrefix("temp-") {
                        try await client.deleteTask(id: targetId)
                    }

                case let .createProject(name):
                    _ = try await client.createProject(name: name)
                }
            } catch {
                // Keep network/transient failures; drop 404/400 so one bad op doesn't wedge the queue
                if case OpenTodoAPIError.httpError(let code, _) = error, (400...499).contains(code) {
                    continue
                }
                remaining.append(op)
            }
        }

        save(remaining)
        return remaining
    }

    static func saveWidgetSnapshot(_ snapshot: WidgetSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: widgetSnapshotURL, options: .atomic)
        }
    }

    static func loadWidgetSnapshot() -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: widgetSnapshotURL),
              let snap = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return nil
        }
        return snap
    }
}
