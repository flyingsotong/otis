import SwiftUI

struct TaskInspectorView: View {
    let task: OTTask
    @Bindable var store: TodoStore
    let palette: CraftPalette

    @State private var titleDraft: String = ""
    @State private var notesDraft: String = ""
    @State private var newSubtaskTitle: String = ""
    @State private var customDate: Date = Date()
    @State private var showDatePicker: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top bar
            HStack {
                Text(store.projectName(for: task.projectId))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(palette.ink3)
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        store.selectedTaskId = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(palette.ink3)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .frame(height: 52)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Title + Checkbox
                    HStack(alignment: .top, spacing: 10) {
                        CraftCheckbox(
                            isChecked: task.isCompleted,
                            priority: task.priority,
                            palette: palette
                        ) {
                            Task { await store.toggleCompletion(task) }
                        }
                        .padding(.top, 4)

                        TextField("Task title", text: $titleDraft, axis: .vertical)
                            .textFieldStyle(.plain)
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(palette.ink)
                            .onSubmit { saveTitle() }
                    }

                    TaskLinkPills(
                        links: OTLinkHelper.extractLinks(from: titleDraft),
                        palette: palette
                    )

                    // Quick Schedule Pills
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Schedule")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(palette.ink3)

                        HStack(spacing: 5) {
                            schedulePill("Today", active: task.due?.isToday == true) {
                                Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.todayYMD)) }
                            }
                            schedulePill("Tomorrow", active: task.due?.isTomorrow == true) {
                                Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.tomorrowYMD)) }
                            }
                            schedulePill("Next Week", active: false) {
                                Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.nextWeekYMD)) }
                            }
                            if task.due != nil {
                                schedulePill("Clear", active: false) {
                                    Task { await store.updateTask(id: task.id, dueDate: .some(nil)) }
                                }
                            }
                        }

                        Button {
                            customDate = task.due?.parsedDate ?? Date()
                            showDatePicker.toggle()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 11.5))
                                Text(task.due?.displayLabel ?? "Pick a date…")
                                    .font(.system(size: 12))
                            }
                            .foregroundStyle(task.due?.isToday == true ? palette.todayBlue : palette.ink2)
                        }
                        .buttonStyle(.plain)

                        if showDatePicker {
                            DatePicker(
                                "",
                                selection: $customDate,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .onChange(of: customDate) { _, newVal in
                                let ymd = OTDateHelper.formatYMD(newVal)
                                Task { await store.updateTask(id: task.id, dueDate: .some(ymd)) }
                            }
                        }
                    }

                    // Project & Priority
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Project")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(palette.ink3)

                            Menu {
                                Button("Inbox") {
                                    Task { await store.updateTask(id: task.id, projectId: .some(nil)) }
                                }
                                Divider()
                                ForEach(store.projects) { proj in
                                    Button(proj.name) {
                                        Task { await store.updateTask(id: task.id, projectId: .some(proj.id)) }
                                    }
                                }
                            } label: {
                                Text(store.projectName(for: task.projectId))
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(palette.ink)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(palette.pillBg))
                            }
                            .menuStyle(.borderlessButton)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(alignment: .leading, spacing: 5) {
                            Text("Priority")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(palette.ink3)

                            HStack(spacing: 4) {
                                ForEach([1, 2, 3, 4], id: \.self) { p in
                                    Button {
                                        Task { await store.updateTask(id: task.id, priority: p) }
                                    } label: {
                                        Text("P\(p)")
                                            .font(.system(size: 11.5, weight: task.priority == p ? .semibold : .regular))
                                            .foregroundStyle(task.priority == p ? palette.ink : palette.ink3)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(task.priority == p ? palette.pillActive : palette.pillBg))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 1)

                    // Notes Editor
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Notes")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(palette.ink3)
                            Spacer()
                            if notesDraft != task.description {
                                Button("Save") { saveNotes() }
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(palette.todayBlue)
                                    .buttonStyle(.plain)
                            }
                        }

                        TextEditor(text: $notesDraft)
                            .font(.system(size: 13))
                            .foregroundStyle(palette.ink2)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 110)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(palette.sheet)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(palette.hairline, lineWidth: 0.75)
                                    )
                            )

                        TaskLinkPills(
                            links: OTLinkHelper.extractLinks(from: notesDraft),
                            palette: palette
                        )
                        .padding(.top, 2)
                    }

                    // Subtasks
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Subtasks")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(palette.ink3)

                        let subs = store.subtasks(for: task.id)
                        ForEach(subs) { sub in
                            HStack(spacing: 8) {
                                CraftCheckbox(
                                    isChecked: sub.isCompleted,
                                    priority: sub.priority,
                                    palette: palette
                                ) {
                                    Task { await store.toggleCompletion(sub) }
                                }
                                Text(OTLinkHelper.attributedText(sub.title, linkColor: palette.todayBlue))
                                    .font(.system(size: 13))
                                    .foregroundStyle(sub.isCompleted ? palette.ink3 : palette.ink)
                                    .tint(palette.todayBlue)
                                    .strikethrough(sub.isCompleted)
                                Spacer()
                            }
                        }

                        HStack(spacing: 8) {
                            Image(systemName: "plus")
                                .font(.system(size: 11))
                                .foregroundStyle(palette.ink3)
                            TextField("Add subtask…", text: $newSubtaskTitle)
                                .textFieldStyle(.plain)
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.ink)
                                .onSubmit {
                                    let text = newSubtaskTitle
                                    newSubtaskTitle = ""
                                    Task {
                                        await store.createTask(
                                            title: text,
                                            projectId: task.projectId,
                                            parentId: task.id
                                        )
                                    }
                                }
                        }
                        .padding(.top, 2)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }

            // Footer
            HStack {
                Button(role: .destructive) {
                    Task { await store.deleteTask(task) }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "trash")
                            .font(.system(size: 11.5))
                        Text("Delete")
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(palette.overdueRed)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(store.syncStatus.isConnected ? "Synced" : "Local")
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.ink3)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .overlay(alignment: .top) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }
        }
        .background(palette.sheetPure)
        .onAppear { syncDrafts() }
        .onChange(of: task.id) { _, _ in syncDrafts() }
        .onDisappear {
            saveTitle()
            saveNotes()
        }
    }

    private func schedulePill(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 11.5, weight: active ? .medium : .regular))
                .foregroundStyle(active ? palette.todayBlue : palette.ink2)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .fixedSize()
                .background(Capsule().fill(active ? palette.todayBlue.opacity(0.12) : palette.pillBg))
        }
        .buttonStyle(.plain)
    }

    private func syncDrafts() {
        titleDraft = task.title
        notesDraft = task.description
        showDatePicker = false
    }

    private func saveTitle() {
        let cleaned = titleDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned != task.title else { return }
        Task { await store.updateTask(id: task.id, title: cleaned) }
    }

    private func saveNotes() {
        guard notesDraft != task.description else { return }
        Task { await store.updateTask(id: task.id, description: notesDraft) }
    }
}
