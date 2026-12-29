import Foundation
import Observation
#if canImport(WidgetKit)
import WidgetKit
#endif

struct TaskGroupSection: Identifiable {
    let id: String
    let title: String
    let projectId: String?
    let isInbox: Bool
    let tasks: [OTTask]
}

@MainActor
@Observable
final class TodoStore {
    // Data
    var tasks: [OTTask] = []
    var projects: [OTProject] = []
    var sections: [OTSection] = []
    var labels: [OTLabel] = []

    // UI State
    var destination: SidebarDestination = .tasks
    var activeFilter: TaskFilterTab = .all
    var searchQuery: String = ""
    var isSearchExpanded: Bool = false
    var showCompleted: Bool = false
    var isCompactDensity: Bool = false
    var selectedTaskId: String?
    var collapsedGroupIds: Set<String> = Set(
        KeychainService.sharedDefaults.stringArray(forKey: "otis.collapsedGroupIds") ?? []
    )
    var quickAddGroupId: String?

    // Connection & Offline Outbox State
    var serverURL: String = KeychainService.serverURL
    var appearanceMode: OtisAppearanceMode = OtisAppearanceMode(
        rawValue: KeychainService.sharedDefaults.string(forKey: "otis.appearanceMode") ?? ""
    ) ?? .system {
        didSet {
            KeychainService.sharedDefaults.set(appearanceMode.rawValue, forKey: "otis.appearanceMode")
        }
    }
    var syncStatus: SyncStatus = .disconnected
    var showConnectionSheet: Bool = false
    var showNewProjectSheet: Bool = false
    var lastError: String?
    var pendingOutboxCount: Int = 0

    private var client: OpenTodoClient?
    private var sseTask: Task<Void, Never>?
    private var sseDebounceTask: Task<Void, Never>?

    private var cacheURL: URL {
        KeychainService.sharedContainerURL.appendingPathComponent("cache.json")
    }

    init() {
        loadCache()
        pendingOutboxCount = OfflineOutbox.load().count
        if let token = KeychainService.loadToken(), !token.isEmpty, !serverURL.isEmpty {
            client = OpenTodoClient(baseURL: serverURL, token: token)
            Task {
                await syncNow()
                startSSE(baseURL: serverURL, token: token)
            }
        } else {
            syncStatus = .disconnected
        }
    }

    var hostDisplayName: String {
        URL(string: serverURL)?.host ?? serverURL
    }

    var hasToken: Bool {
        guard let t = KeychainService.loadToken() else { return false }
        return !t.isEmpty && !serverURL.isEmpty
    }

    var selectedTask: OTTask? {
        guard let id = selectedTaskId else { return nil }
        return tasks.first { $0.id == id }
    }

    var currentTitle: String {
        switch destination {
        case .allTasks: return "All Tasks"
        case .tasks: return "Tasks"
        case .upcoming: return "Upcoming"
        case .project(let id):
            return projects.first(where: { $0.id == id })?.name ?? "Project"
        case .label(let name):
            return "#\(name)"
        }
    }

    // MARK: - Connection Management

    func connect(url: String, token: String) async -> String? {
        let normalized = KeychainService.normalizeURL(url)
        let cleanedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return "Please enter your OpenTodo server URL." }
        guard !cleanedToken.isEmpty else { return "Please paste your OpenTodo API token (starts with ot_)." }

        syncStatus = .connecting
        let testClient = OpenTodoClient(baseURL: normalized, token: cleanedToken)
        do {
            try await testClient.verifyConnection()
            KeychainService.serverURL = normalized
            KeychainService.saveToken(cleanedToken)
            serverURL = normalized
            client = testClient
            await syncNow()
            startSSE(baseURL: normalized, token: cleanedToken)
            return nil
        } catch {
            syncStatus = .error(error.localizedDescription)
            return error.localizedDescription
        }
    }

    func disconnect() {
        sseTask?.cancel()
        sseTask = nil
        KeychainService.deleteToken()
        client = nil
        syncStatus = .disconnected
    }

    func handleSceneBecameActive() {
        guard let token = KeychainService.loadToken(), !token.isEmpty, !serverURL.isEmpty else { return }
        if client == nil {
            client = OpenTodoClient(baseURL: serverURL, token: token)
        }
        Task {
            await syncNow()
            startSSE(baseURL: serverURL, token: token)
        }
    }

    // MARK: - Sync & Outbox Flush

    func syncNow() async {
        guard let client else {
            syncStatus = .disconnected
            return
        }
        syncStatus = .syncing
        lastError = nil

        // 1. Flush any queued offline mutations (including tasks added from the Share Extension)
        let remaining = await OfflineOutbox.flush(using: client)
        pendingOutboxCount = remaining.count

        // 2. Fetch fresh server state
        do {
            async let fetchedTasks = client.fetchTasks()
            async let fetchedProjects = client.fetchProjects()
            async let fetchedSections = client.fetchSections()
            async let fetchedLabels = client.fetchLabels()

            let (t, p, s, l) = try await (fetchedTasks, fetchedProjects, fetchedSections, fetchedLabels)
            self.tasks = t
            self.projects = p
            self.sections = s
            self.labels = l
            self.syncStatus = .synced(Date())
            saveCache()
            exportWidgetSnapshot()
        } catch {
            self.lastError = error.localizedDescription
            self.syncStatus = .error("Offline")
        }
    }

    private func startSSE(baseURL: String, token: String) {
        sseTask?.cancel()
        guard let client else { return }
        sseTask = Task { [weak self] in
            let stream = client.eventStream(baseURL: baseURL, token: token)
            for await _ in stream {
                guard let self, !Task.isCancelled else { break }
                self.scheduleDebouncedSync()
            }
        }
    }

    private func scheduleDebouncedSync() {
        sseDebounceTask?.cancel()
        sseDebounceTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            guard let self, !Task.isCancelled else { return }
            await self.syncNow()
        }
    }

    // MARK: - Local Cache & Widget Snapshot

    private func loadCache() {
        guard let data = try? Data(contentsOf: cacheURL),
              let cached = try? JSONDecoder().decode(OTLocalCache.self, from: data) else { return }
        self.tasks = cached.tasks
        self.projects = cached.projects
        self.sections = cached.sections
        self.labels = cached.labels
    }

    private func saveCache() {
        let cache = OTLocalCache(
            tasks: tasks,
            projects: projects,
            sections: sections,
            labels: labels,
            savedAt: Date()
        )
        if let data = try? JSONEncoder().encode(cache) {
            try? data.write(to: cacheURL, options: .atomic)
        }
    }

    private func exportWidgetSnapshot() {
        let openTopLevel = tasks.filter { !$0.isDeleted && !$0.isSubtask && !$0.isCompleted }
        let dueTodayOrOverdue = openTopLevel
            .filter { task in
                guard let due = task.due else { return false }
                return due.isToday || due.isOverdue
            }
            .sorted { lhs, rhs in
                if lhs.priority != rhs.priority { return lhs.priority < rhs.priority }
                return (lhs.due?.date ?? "") < (rhs.due?.date ?? "")
            }

        let overdueCount = dueTodayOrOverdue.filter { $0.due?.isOverdue == true }.count
        let todayCount = dueTodayOrOverdue.count

        let snapshotTasks = dueTodayOrOverdue.prefix(6).map { task in
            WidgetSnapshotTask(
                id: task.id,
                title: task.title.isEmpty ? "Untitled task" : task.title,
                dueLabel: task.due?.displayLabel ?? "Today",
                isOverdue: task.due?.isOverdue == true,
                isToday: task.due?.isToday == true,
                projectName: projectName(for: task.projectId),
                priority: task.priority
            )
        }

        let snapshot = WidgetSnapshot(
            updatedAt: Date(),
            todayCount: todayCount,
            overdueCount: overdueCount,
            tasks: snapshotTasks
        )
        OfflineOutbox.saveWidgetSnapshot(snapshot)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    // MARK: - Filtering & Grouping

    func projectName(for projectId: String?) -> String {
        guard let projectId, !projectId.isEmpty else { return "Inbox" }
        return projects.first(where: { $0.id == projectId })?.name ?? "Inbox"
    }

    func subtasks(for parentId: String) -> [OTTask] {
        tasks
            .filter { $0.parentId == parentId && !$0.isDeleted }
            .sorted { $0.position < $1.position }
    }

    var filteredTopLevelTasks: [OTTask] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return tasks.filter { task in
            guard !task.isDeleted, !task.isSubtask else { return false }
            if !showCompleted && task.isCompleted { return false }

            switch destination {
            case .allTasks:
                break
            case .tasks:
                switch activeFilter {
                case .inbox:
                    if let pid = task.projectId, !pid.isEmpty { return false }
                case .today:
                    guard let due = task.due, (due.isToday || due.isOverdue) else { return false }
                case .upcoming:
                    guard let due = task.due, !due.isToday, !due.isOverdue else { return false }
                case .all:
                    break
                }
            case .upcoming:
                guard task.due != nil else { return false }
            case .project(let pid):
                guard task.projectId == pid else { return false }
            case .label(let labelName):
                guard task.labels.contains(labelName) else { return false }
            }

            if !query.isEmpty {
                let inTitle = task.title.lowercased().contains(query)
                let inDesc = task.description.lowercased().contains(query)
                let inLabels = task.labels.contains { $0.lowercased().contains(query) }
                let inProject = projectName(for: task.projectId).lowercased().contains(query)
                if !(inTitle || inDesc || inLabels || inProject) { return false }
            }

            return true
        }
        .sorted { lhs, rhs in
            if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
            if lhs.priority != rhs.priority { return lhs.priority < rhs.priority }
            if let ld = lhs.due?.date, let rd = rhs.due?.date, ld != rd { return ld < rd }
            if (lhs.due == nil) != (rhs.due == nil) { return lhs.due != nil }
            return lhs.position < rhs.position
        }
    }

    var groupedSections: [TaskGroupSection] {
        let visible = filteredTopLevelTasks

        if case .project(let projectId) = destination {
            let projSections = sections.filter { $0.projectId == projectId }
            if projSections.isEmpty {
                return [
                    TaskGroupSection(
                        id: "project-\(projectId)",
                        title: projectName(for: projectId),
                        projectId: projectId,
                        isInbox: false,
                        tasks: visible
                    )
                ]
            }

            var result: [TaskGroupSection] = []
            let unsectioned = visible.filter { $0.sectionId == nil || $0.sectionId?.isEmpty == true }
            if !unsectioned.isEmpty {
                result.append(TaskGroupSection(
                    id: "project-\(projectId)-general",
                    title: projectName(for: projectId),
                    projectId: projectId,
                    isInbox: false,
                    tasks: unsectioned
                ))
            }
            for sec in projSections {
                let secTasks = visible.filter { $0.sectionId == sec.id }
                result.append(TaskGroupSection(
                    id: "section-\(sec.id)",
                    title: sec.name,
                    projectId: projectId,
                    isInbox: false,
                    tasks: secTasks
                ))
            }
            return result
        }

        var groups: [TaskGroupSection] = []
        let inboxTasks = visible.filter { $0.projectId == nil || $0.projectId?.isEmpty == true }
        if !inboxTasks.isEmpty || (destination == .tasks && (activeFilter == .inbox || activeFilter == .all)) {
            groups.append(TaskGroupSection(
                id: "inbox",
                title: "Inbox",
                projectId: nil,
                isInbox: true,
                tasks: inboxTasks
            ))
        }

        for proj in projects {
            let projTasks = visible.filter { $0.projectId == proj.id }
            if !projTasks.isEmpty {
                groups.append(TaskGroupSection(
                    id: "project-\(proj.id)",
                    title: proj.name,
                    projectId: proj.id,
                    isInbox: false,
                    tasks: projTasks
                ))
            }
        }

        return groups
    }

    // MARK: - Task Mutations (Optimistic + Offline Outbox Fallback)

    func createTask(
        title: String,
        description: String = "",
        projectId: String? = nil,
        parentId: String? = nil,
        dueDate: String? = nil,
        priority: Int = 4,
        labels: [String] = []
    ) async {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        let resolvedDue: String? = dueDate ?? (destination == .tasks && activeFilter == .today ? OTDateHelper.todayYMD : nil)
        let resolvedProject: String? = projectId ?? {
            if case .project(let pid) = destination { return pid }
            return nil
        }()

        let tempId = "temp-\(UUID().uuidString)"
        let optimistic = OTTask(
            id: tempId,
            title: cleaned,
            description: description,
            due: resolvedDue.map { OTDue(date: $0) },
            priority: priority,
            projectId: resolvedProject,
            parentId: parentId,
            labels: labels,
            createdAt: Date().timeIntervalSince1970 * 1000
        )
        tasks.insert(optimistic, at: 0)
        saveCache()
        exportWidgetSnapshot()

        guard let client else {
            OfflineOutbox.enqueue(.createTask(
                tempId: tempId,
                title: cleaned,
                description: description,
                projectId: resolvedProject,
                parentId: parentId,
                dueDate: resolvedDue,
                priority: priority,
                labels: labels
            ))
            pendingOutboxCount = OfflineOutbox.load().count
            return
        }

        do {
            let created = try await client.createTask(
                title: cleaned,
                description: description,
                projectId: resolvedProject,
                parentId: parentId,
                dueDate: resolvedDue,
                priority: priority,
                labels: labels
            )
            if let idx = tasks.firstIndex(where: { $0.id == tempId }) {
                tasks[idx] = created
            } else {
                tasks.insert(created, at: 0)
            }
            if selectedTaskId == tempId { selectedTaskId = created.id }
            saveCache()
            exportWidgetSnapshot()
        } catch {
            OfflineOutbox.enqueue(.createTask(
                tempId: tempId,
                title: cleaned,
                description: description,
                projectId: resolvedProject,
                parentId: parentId,
                dueDate: resolvedDue,
                priority: priority,
                labels: labels
            ))
            pendingOutboxCount = OfflineOutbox.load().count
            lastError = "Queued offline (\(pendingOutboxCount) pending)"
        }
    }

    func toggleCompletion(_ task: OTTask) async {
        let newCompletedAt: Double? = task.isCompleted ? nil : Date().timeIntervalSince1970 * 1000
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[idx].completedAt = newCompletedAt
        }
        saveCache()
        exportWidgetSnapshot()

        let fields: [String: Any] = ["completed_at": newCompletedAt ?? NSNull()]
        guard let body = try? JSONSerialization.data(withJSONObject: fields) else { return }

        guard let client else {
            OfflineOutbox.enqueue(.patchTask(id: task.id, jsonBody: body))
            pendingOutboxCount = OfflineOutbox.load().count
            return
        }

        do {
            let updated = try await client.patchTask(id: task.id, jsonBody: body)
            if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
                tasks[idx] = updated
            }
            saveCache()
            exportWidgetSnapshot()
        } catch {
            OfflineOutbox.enqueue(.patchTask(id: task.id, jsonBody: body))
            pendingOutboxCount = OfflineOutbox.load().count
            lastError = "Queued offline (\(pendingOutboxCount) pending)"
        }
    }

    func updateTask(
        id: String,
        title: String? = nil,
        description: String? = nil,
        dueDate: String?? = nil,
        priority: Int? = nil,
        projectId: String?? = nil,
        labels: [String]? = nil
    ) async {
        var fields: [String: Any] = [:]

        if let idx = tasks.firstIndex(where: { $0.id == id }) {
            if let title {
                tasks[idx].title = title
                fields["title"] = title
            }
            if let description {
                tasks[idx].description = description
                fields["description"] = description
            }
            if let dueDate {
                if let ymd = dueDate, !ymd.isEmpty {
                    tasks[idx].due = OTDue(date: ymd)
                    fields["due"] = ["date": ymd]
                } else {
                    tasks[idx].due = nil
                    fields["due"] = NSNull()
                }
            }
            if let priority {
                tasks[idx].priority = priority
                fields["priority"] = priority
            }
            if let projectId {
                tasks[idx].projectId = projectId
                fields["project_id"] = projectId ?? NSNull()
            }
            if let labels {
                tasks[idx].labels = labels
                fields["labels"] = labels
            }
        }
        saveCache()
        exportWidgetSnapshot()

        guard !fields.isEmpty, let body = try? JSONSerialization.data(withJSONObject: fields) else { return }

        guard let client else {
            OfflineOutbox.enqueue(.patchTask(id: id, jsonBody: body))
            pendingOutboxCount = OfflineOutbox.load().count
            return
        }

        do {
            let updated = try await client.patchTask(id: id, jsonBody: body)
            if let idx = tasks.firstIndex(where: { $0.id == id }) {
                tasks[idx] = updated
            }
            saveCache()
            exportWidgetSnapshot()
        } catch {
            OfflineOutbox.enqueue(.patchTask(id: id, jsonBody: body))
            pendingOutboxCount = OfflineOutbox.load().count
            lastError = "Queued offline (\(pendingOutboxCount) pending)"
        }
    }

    func deleteTask(_ task: OTTask) async {
        tasks.removeAll { $0.id == task.id }
        if selectedTaskId == task.id { selectedTaskId = nil }
        saveCache()
        exportWidgetSnapshot()

        guard let client else {
            OfflineOutbox.enqueue(.deleteTask(id: task.id))
            pendingOutboxCount = OfflineOutbox.load().count
            return
        }

        do {
            try await client.deleteTask(id: task.id)
        } catch {
            OfflineOutbox.enqueue(.deleteTask(id: task.id))
            pendingOutboxCount = OfflineOutbox.load().count
            lastError = "Queued offline (\(pendingOutboxCount) pending)"
        }
    }

    func createProject(name: String) async {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        guard let client else {
            OfflineOutbox.enqueue(.createProject(name: cleaned))
            pendingOutboxCount = OfflineOutbox.load().count
            return
        }
        do {
            let created = try await client.createProject(name: cleaned)
            projects.append(created)
            destination = .project(created.id)
            saveCache()
        } catch {
            OfflineOutbox.enqueue(.createProject(name: cleaned))
            pendingOutboxCount = OfflineOutbox.load().count
            lastError = "Queued offline (\(pendingOutboxCount) pending)"
        }
    }

    func toggleGroupCollapsed(_ id: String) {
        if collapsedGroupIds.contains(id) {
            collapsedGroupIds.remove(id)
        } else {
            collapsedGroupIds.insert(id)
        }
        KeychainService.sharedDefaults.set(Array(collapsedGroupIds), forKey: "otis.collapsedGroupIds")
    }
}
