import SwiftUI

struct IOSQuickAddSheet: View {
    @Bindable var store: TodoStore
    let initialProjectId: String?
    let palette: CraftPalette
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var selectedDue: String? = OTDateHelper.todayYMD
    @State private var selectedProjectId: String? = nil
    @State private var selectedPriority: Int = 4
    @FocusState private var titleFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField("New task…", text: $title, axis: .vertical)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(palette.ink)
                .focused($titleFocused)
                .submitLabel(.done)
                .onSubmit { submit() }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    dueChip("Today", value: OTDateHelper.todayYMD)
                    dueChip("Tomorrow", value: OTDateHelper.tomorrowYMD)
                    dueChip("Someday", value: nil)

                    Menu {
                        Button("Inbox") { selectedProjectId = nil }
                        Divider()
                        ForEach(store.projects) { proj in
                            Button(proj.name) { selectedProjectId = proj.id }
                        }
                    } label: {
                        Text(store.projectName(for: selectedProjectId))
                            .font(.system(size: 13))
                            .foregroundStyle(palette.ink2)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(palette.pillBg))
                    }

                    Menu {
                        ForEach([1, 2, 3, 4], id: \.self) { p in
                            Button("Priority P\(p)") { selectedPriority = p }
                        }
                    } label: {
                        Text("P\(selectedPriority)")
                            .font(.system(size: 13, weight: selectedPriority < 4 ? .semibold : .regular))
                            .foregroundStyle(selectedPriority < 4 ? palette.todayBlue : palette.ink2)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(palette.pillBg))
                    }
                }
            }

            HStack {
                Button("Cancel") { dismiss() }
                    .font(.system(size: 14))
                    .foregroundStyle(palette.ink3)

                Spacer()

                Button {
                    submit()
                } label: {
                    Text("Add Task")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.plusInk)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8.5)
                        .background(Capsule().fill(palette.plusBg))
                }
                .buttonStyle(.plain)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.top, 4)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .background(palette.sheetPure.ignoresSafeArea())
        .onAppear {
            selectedProjectId = initialProjectId
            titleFocused = true
        }
    }

    private func dueChip(_ label: String, value: String?) -> some View {
        let active = selectedDue == value
        return Button {
            selectedDue = value
        } label: {
            Text(label)
                .font(.system(size: 13, weight: active ? .semibold : .regular))
                .foregroundStyle(active ? palette.todayBlue : palette.ink2)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? palette.todayBlue.opacity(0.14) : palette.pillBg))
        }
        .buttonStyle(.plain)
    }

    private func submit() {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        dismiss()
        Task {
            await store.createTask(
                title: cleaned,
                projectId: selectedProjectId,
                dueDate: selectedDue,
                priority: selectedPriority
            )
        }
    }
}
