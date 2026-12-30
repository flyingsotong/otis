import SwiftUI

struct IOSTaskDetailSheet: View {
    let task: OTTask
    @Bindable var store: TodoStore
    let palette: CraftPalette
    @Environment(\.dismiss) private var dismiss

    @State private var titleDraft: String = ""
    @State private var notesDraft: String = ""
    @State private var newSubtaskTitle: String = ""
    @State private var customDate: Date = Date()
    @State private var showDatePicker: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Title + Checkbox
                    HStack(alignment: .top, spacing: 12) {
                        CraftCheckbox(
                            isChecked: task.isCompleted,
                            priority: task.priority,
                            palette: palette,
                            size: 21,
                            cornerRadius: 6
                        ) {
                            Task { await store.toggleCompletion(task) }
                        }
                        .padding(.top, 3)

                        TextField("Task title", text: $titleDraft, axis: .vertical)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(palette.ink)
                            .onSubmit { saveTitle() }
                    }

                    TaskLinkPills(
                        links: OTLinkHelper.extractLinks(from: titleDraft),
                        palette: palette,
                        fontSize: 12.5
                    )

                    // Quick Schedule Pills
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Schedule")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.ink3)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                pillButton("Today", active: task.due?.isToday == true) {
                                    Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.todayYMD)) }
                                }
                                pillButton("Tomorrow", active: task.due?.isTomorrow == true) {
                                    Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.tomorrowYMD)) }
                                }
                                pillButton("Next Week", active: false) {
                                    Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.nextWeekYMD)) }
                                }
                                pillButton(task.due?.displayLabel ?? "Pick Date", active: showDatePicker) {
                                    customDate = task.due?.parsedDate ?? Date()
                                    withAnimation { showDatePicker.toggle() }
                                }
                                if task.due != nil {
                                    pillButton("Clear", active: false) {
                                        Task { await store.updateTask(id: task.id, dueDate: .some(nil)) }
                                    }
                                }
                            }
                        }

                        if showDatePicker {
                            DatePicker("", selection: $customDate, displayedComponents: .date)
                                .datePickerStyle(.graphical)
                                .labelsHidden()
                                .onChange(of: customDate) { _, newVal in
                                    Task {
                                        await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.formatYMD(newVal)))
                                    }
                                }
                        }
                    }

                    // Project & Priority
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Project")
                                .font(.system(size: 12, weight: .medium))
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
                                HStack(spacing: 6) {
                                    Text(store.projectName(for: task.projectId))
                                        .font(.system(size: 13.5, weight: .medium))
                                        .lineLimit(1)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 10))
                                        .foregroundStyle(palette.ink3)
                                }
                                .foregroundStyle(palette.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(palette.pillBg))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Priority")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(palette.ink3)

                            HStack(spacing: 5) {
                                ForEach([1, 2, 3, 4], id: \.self) { p in
                                    Button {
                                        Task { await store.updateTask(id: task.id, priority: p) }
                                    } label: {
                                        Text("P\(p)")
                                            .font(.system(size: 12.5, weight: task.priority == p ? .semibold : .regular))
                                            .foregroundStyle(task.priority == p ? palette.ink : palette.ink3)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 6)
                                            .background(Capsule().fill(task.priority == p ? palette.pillActive : palette.pillBg))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Notes
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Notes")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(palette.ink3)
                            Spacer()
                            if notesDraft != task.description {
                                Button("Save") { saveNotes() }
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(palette.todayBlue)
                            }
                        }

                        TextEditor(text: $notesDraft)
                            .font(.system(size: 14.5))
                            .foregroundStyle(palette.ink2)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 110)
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(palette.sheet)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(palette.hairline, lineWidth: 0.75)
                                    )
                            )

                        TaskLinkPills(
                            links: OTLinkHelper.extractLinks(from: notesDraft),
                            palette: palette,
                            fontSize: 12.5
                        )
                        .padding(.top, 2)
                    }

                    // Subtasks
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Subtasks")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.ink3)

                        ForEach(store.subtasks(for: task.id)) { sub in
                            HStack(spacing: 10) {
                                CraftCheckbox(
                                    isChecked: sub.isCompleted,
                                    priority: sub.priority,
                                    palette: palette,
                                    size: 17,
                                    cornerRadius: 5
                                ) {
                                    Task { await store.toggleCompletion(sub) }
                                }
                                Text(OTLinkHelper.attributedText(sub.title, linkColor: palette.todayBlue))
                                    .font(.system(size: 14.5))
                                    .foregroundStyle(sub.isCompleted ? palette.ink3 : palette.ink)
                                    .tint(palette.todayBlue)
                                    .strikethrough(sub.isCompleted)
                                Spacer()
                            }
                        }

                        HStack(spacing: 10) {
                            Image(systemName: "plus")
                                .font(.system(size: 13))
                                .foregroundStyle(palette.ink3)
                            TextField("Add subtask…", text: $newSubtaskTitle)
                                .font(.system(size: 14.5))
                                .foregroundStyle(palette.ink)
                                .submitLabel(.done)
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

                    // Delete
                    Button(role: .destructive) {
                        Task {
                            await store.deleteTask(task)
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "trash")
                            Text("Delete Task")
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(palette.overdueRed)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.overdueRed.opacity(0.09))
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8)
                }
                .padding(20)
            }
            .background(palette.sheetPure.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(store.projectName(for: task.projectId))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.ink3)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        saveTitle()
                        saveNotes()
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(palette.todayBlue)
                }
            }
        }
        .onAppear {
            titleDraft = task.title
            notesDraft = task.description
        }
        .onDisappear {
            saveTitle()
            saveNotes()
        }
    }

    private func pillButton(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: active ? .semibold : .regular))
                .foregroundStyle(active ? palette.todayBlue : palette.ink2)
                .padding(.horizontal, 12)
                .padding(.vertical, 6.5)
                .background(Capsule().fill(active ? palette.todayBlue.opacity(0.14) : palette.pillBg))
        }
        .buttonStyle(.plain)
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
