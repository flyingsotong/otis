import WidgetKit
import SwiftUI

struct OtisWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct OtisTodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> OtisWidgetEntry {
        OtisWidgetEntry(
            date: Date(),
            snapshot: WidgetSnapshot(
                updatedAt: Date(),
                todayCount: 3,
                overdueCount: 0,
                tasks: [
                    WidgetSnapshotTask(id: "1", title: "Review project outline", dueLabel: "Today", isOverdue: false, isToday: true, projectName: "Inbox", priority: 2),
                    WidgetSnapshotTask(id: "2", title: "Book Friday dinner", dueLabel: "Today", isOverdue: false, isToday: true, projectName: "Personal", priority: 4),
                    WidgetSnapshotTask(id: "3", title: "Check domain renewal", dueLabel: "Today", isOverdue: false, isToday: true, projectName: "Studio", priority: 3)
                ]
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (OtisWidgetEntry) -> Void) {
        if let snap = OfflineOutbox.loadWidgetSnapshot() {
            completion(OtisWidgetEntry(date: Date(), snapshot: snap))
        } else {
            completion(placeholder(in: context))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<OtisWidgetEntry>) -> Void) {
        let snap = OfflineOutbox.loadWidgetSnapshot() ?? WidgetSnapshot(
            updatedAt: Date(),
            todayCount: 0,
            overdueCount: 0,
            tasks: []
        )
        let entry = OtisWidgetEntry(date: Date(), snapshot: snap)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct OtisTodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: OtisWidgetEntry

    private var palette: CraftPalette {
        CraftPalette(isDark: colorScheme == .dark)
    }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            lockScreenView
        case .systemSmall:
            smallHomeView
        default:
            mediumHomeView
        }
    }

    private var lockScreenView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "checkmark.square")
                    .font(.system(size: 11, weight: .semibold))
                Text("Otis · \(entry.snapshot.todayCount) Today")
                    .font(.system(size: 11.5, weight: .semibold))
            }
            if let first = entry.snapshot.tasks.first {
                Text(first.title)
                    .font(.system(size: 12))
                    .lineLimit(2)
            } else {
                Text("All clear for today")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(URL(string: "otis://today"))
    }

    private var smallHomeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.ink)
                Spacer()
                Text("\(entry.snapshot.todayCount)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.todayBlue)
            }

            if entry.snapshot.tasks.isEmpty {
                Spacer()
                Text("All clear")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(palette.ink3)
                Spacer()
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(entry.snapshot.tasks.prefix(3)) { task in
                        HStack(alignment: .top, spacing: 6) {
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .strokeBorder(task.isOverdue ? palette.overdueRed : palette.checkBorder, lineWidth: 1.2)
                                .frame(width: 11, height: 11)
                                .padding(.top, 2)
                            Text(task.title)
                                .font(.system(size: 12))
                                .foregroundStyle(palette.ink)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(2)
        .containerBackground(palette.sheet, for: .widget)
        .widgetURL(URL(string: "otis://today"))
    }

    private var mediumHomeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.ink2)
                    Text("Today")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(palette.ink)
                }
                Spacer()
                Text("\(entry.snapshot.todayCount) open")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(palette.todayBlue)
            }

            if entry.snapshot.tasks.isEmpty {
                Spacer()
                Text("All clear for today.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(palette.ink3)
                Spacer()
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(entry.snapshot.tasks.prefix(4)) { task in
                        Link(destination: URL(string: "otis://task/\(task.id)") ?? URL(string: "otis://today")!) {
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                    .strokeBorder(task.isOverdue ? palette.overdueRed : palette.checkBorder, lineWidth: 1.2)
                                    .frame(width: 13, height: 13)
                                Text(task.title)
                                    .font(.system(size: 13))
                                    .foregroundStyle(palette.ink)
                                    .lineLimit(1)
                                Spacer()
                                Text(task.projectName)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(palette.ink3)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(2)
        .containerBackground(palette.sheet, for: .widget)
        .widgetURL(URL(string: "otis://today"))
    }
}

@main
struct OtisWidgetBundle: WidgetBundle {
    var body: some Widget {
        OtisTodayWidget()
    }
}

struct OtisTodayWidget: Widget {
    let kind: String = "OtisTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OtisTodayProvider()) { entry in
            OtisTodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Otis Today")
        .description("View today's OpenTodo tasks at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
