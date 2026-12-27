import Foundation

// MARK: - OpenTodo v1.13.3 REST API Models

struct OTDue: Codable, Hashable, Sendable {
    var date: String          // Floating YYYY-MM-DD
    var time: String?         // Optional HH:MM
    var tz: String?

    init(date: String, time: String? = nil, tz: String? = nil) {
        self.date = date
        self.time = time
        self.tz = tz
    }

    var parsedDate: Date? {
        OTDateHelper.parseYMD(date)
    }

    var isToday: Bool {
        guard let d = parsedDate else { return false }
        return Calendar.current.isDateInToday(d)
    }

    var isTomorrow: Bool {
        guard let d = parsedDate else { return false }
        return Calendar.current.isDateInTomorrow(d)
    }

    var isOverdue: Bool {
        guard let d = parsedDate else { return false }
        let startOfToday = Calendar.current.startOfDay(for: Date())
        return d < startOfToday
    }

    var displayLabel: String {
        guard let d = parsedDate else { return date }
        if Calendar.current.isDateInToday(d) {
            if let time, !time.isEmpty { return "Today, \(time)" }
            return "Today"
        }
        if Calendar.current.isDateInTomorrow(d) {
            return "Tomorrow"
        }
        if Calendar.current.isDateInYesterday(d) {
            return "Yesterday"
        }
        let cal = Calendar.current
        if let days = cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: d).day,
           days > 1 && days < 7 {
            return OTDateHelper.weekdayFormatter.string(from: d)
        }
        let sameYear = cal.component(.year, from: d) == cal.component(.year, from: Date())
        return sameYear
            ? OTDateHelper.shortDateFormatter.string(from: d)
            : OTDateHelper.fullDateFormatter.string(from: d)
    }
}

struct OTTask: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var description: String
    var due: OTDue?
    var deadline: String?
    var priority: Int
    var projectId: String?
    var sectionId: String?
    var parentId: String?
    var labels: [String]
    var position: Double
    var createdAt: Double?
    var completedAt: Double?
    var deletedAt: Double?
    var evening: Bool
    var recurrence: String?

    var isCompleted: Bool { completedAt != nil }
    var isDeleted: Bool { deletedAt != nil }
    var isSubtask: Bool { parentId != nil && !(parentId?.isEmpty ?? true) }

    enum CodingKeys: String, CodingKey {
        case id, title, description, due, deadline, priority, labels, position, evening, recurrence
        case projectId = "project_id"
        case sectionId = "section_id"
        case parentId = "parent_id"
        case createdAt = "created_at"
        case completedAt = "completed_at"
        case deletedAt = "deleted_at"
    }

    init(
        id: String,
        title: String,
        description: String = "",
        due: OTDue? = nil,
        deadline: String? = nil,
        priority: Int = 4,
        projectId: String? = nil,
        sectionId: String? = nil,
        parentId: String? = nil,
        labels: [String] = [],
        position: Double = 0,
        createdAt: Double? = nil,
        completedAt: Double? = nil,
        deletedAt: Double? = nil,
        evening: Bool = false,
        recurrence: String? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.due = due
        self.deadline = deadline
        self.priority = priority
        self.projectId = projectId
        self.sectionId = sectionId
        self.parentId = parentId
        self.labels = labels
        self.position = position
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.deletedAt = deletedAt
        self.evening = evening
        self.recurrence = recurrence
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        due = try c.decodeIfPresent(OTDue.self, forKey: .due)
        deadline = try c.decodeIfPresent(String.self, forKey: .deadline)
        priority = try c.decodeIfPresent(Int.self, forKey: .priority) ?? 4
        projectId = try c.decodeIfPresent(String.self, forKey: .projectId)
        sectionId = try c.decodeIfPresent(String.self, forKey: .sectionId)
        parentId = try c.decodeIfPresent(String.self, forKey: .parentId)
        labels = try c.decodeIfPresent([String].self, forKey: .labels) ?? []
        position = try c.decodeIfPresent(Double.self, forKey: .position) ?? 0
        createdAt = try c.decodeIfPresent(Double.self, forKey: .createdAt)
        completedAt = try c.decodeIfPresent(Double.self, forKey: .completedAt)
        deletedAt = try c.decodeIfPresent(Double.self, forKey: .deletedAt)
        evening = try c.decodeIfPresent(Bool.self, forKey: .evening) ?? false
        recurrence = try c.decodeIfPresent(String.self, forKey: .recurrence)
    }
}

struct OTProject: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var description: String
    var color: String
    var icon: String?
    var archived: Bool
    var deletedAt: Double?
    var parentId: String?
    var position: Double

    var isActive: Bool { !archived && deletedAt == nil }

    enum CodingKeys: String, CodingKey {
        case id, name, description, color, icon, archived, position
        case deletedAt = "deleted_at"
        case parentId = "parent_id"
    }

    init(
        id: String,
        name: String,
        description: String = "",
        color: String = "",
        icon: String? = nil,
        archived: Bool = false,
        deletedAt: Double? = nil,
        parentId: String? = nil,
        position: Double = 0
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.color = color
        self.icon = icon
        self.archived = archived
        self.deletedAt = deletedAt
        self.parentId = parentId
        self.position = position
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Untitled"
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        color = try c.decodeIfPresent(String.self, forKey: .color) ?? ""
        icon = try c.decodeIfPresent(String.self, forKey: .icon)
        archived = try c.decodeIfPresent(Bool.self, forKey: .archived) ?? false
        deletedAt = try c.decodeIfPresent(Double.self, forKey: .deletedAt)
        parentId = try c.decodeIfPresent(String.self, forKey: .parentId)
        position = try c.decodeIfPresent(Double.self, forKey: .position) ?? 0
    }
}

struct OTSection: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var projectId: String
    var position: Double
    var deletedAt: Double?

    var isActive: Bool { deletedAt == nil }

    enum CodingKeys: String, CodingKey {
        case id, name, position
        case projectId = "project_id"
        case deletedAt = "deleted_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        projectId = try c.decodeIfPresent(String.self, forKey: .projectId) ?? ""
        position = try c.decodeIfPresent(Double.self, forKey: .position) ?? 0
        deletedAt = try c.decodeIfPresent(Double.self, forKey: .deletedAt)
    }
}

struct OTLabel: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var color: String
    var position: Double
    var deletedAt: Double?

    var isActive: Bool { deletedAt == nil }

    enum CodingKeys: String, CodingKey {
        case id, name, color, position
        case deletedAt = "deleted_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        color = try c.decodeIfPresent(String.self, forKey: .color) ?? ""
        position = try c.decodeIfPresent(Double.self, forKey: .position) ?? 0
        deletedAt = try c.decodeIfPresent(Double.self, forKey: .deletedAt)
    }
}

// MARK: - API Wrappers

struct OTTasksResponse: Codable, Sendable {
    let tasks: [OTTask]
}

struct OTProjectsResponse: Codable, Sendable {
    let projects: [OTProject]
}

struct OTSectionsResponse: Codable, Sendable {
    let sections: [OTSection]
}

struct OTLabelsResponse: Codable, Sendable {
    let labels: [OTLabel]
}

struct OTLocalCache: Codable, Sendable {
    var tasks: [OTTask]
    var projects: [OTProject]
    var sections: [OTSection]
    var labels: [OTLabel]
    var savedAt: Date
}

// MARK: - Navigation & Filter Enums

enum SidebarDestination: Hashable, Sendable {
    case allTasks
    case tasks
    case upcoming
    case project(String)
    case label(String)
}

enum TaskFilterTab: String, CaseIterable, Identifiable, Sendable {
    case inbox = "Inbox"
    case today = "Today"
    case upcoming = "Upcoming"
    case all = "All"

    var id: String { rawValue }
}

enum SyncStatus: Equatable, Sendable {
    case disconnected
    case connecting
    case synced(Date)
    case syncing
    case error(String)

    var label: String {
        switch self {
        case .disconnected: return "Not connected"
        case .connecting: return "Connecting…"
        case .synced: return "Synced"
        case .syncing: return "Syncing…"
        case .error(let msg): return msg
        }
    }

    var isConnected: Bool {
        switch self {
        case .synced, .syncing: return true
        default: return false
        }
    }
}

// MARK: - Date Utilities

enum OTDateHelper {
    private static let ymdFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE"
        return f
    }()

    static let shortDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f
    }()

    static let fullDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    static func parseYMD(_ str: String) -> Date? {
        ymdFormatter.date(from: str)
    }

    static func formatYMD(_ date: Date) -> String {
        ymdFormatter.string(from: date)
    }

    static var todayYMD: String {
        formatYMD(Date())
    }

    static var tomorrowYMD: String {
        formatYMD(Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())
    }

    static var nextWeekYMD: String {
        formatYMD(Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date())
    }
}
