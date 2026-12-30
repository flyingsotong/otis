import SwiftUI
import UIKit

struct IOSContentView: View {
    @Bindable var store: TodoStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var showDrawer: Bool = false
    @State private var showQuickAdd: Bool = false
    @State private var quickAddProjectId: String? = nil
    @State private var showSearchBar: Bool = false
    @State private var newProjectName: String = ""
    @FocusState private var searchFocused: Bool

    private var palette: CraftPalette {
        CraftPalette(isDark: colorScheme == .dark)
    }

    var body: some View {
        ZStack(alignment: .leading) {
            VStack(spacing: 0) {
                topCraftBar

                if showSearchBar {
                    inlineSearchBar
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                if store.destination == .tasks {
                    filterPillBar
                }

                floatingCurvedSheet
                    .padding(.horizontal, 10)
                    .padding(.bottom, 8)
            }
            .background(palette.frame.ignoresSafeArea())

            // Edge-swipe Sidebar Drawer
            if showDrawer {
                Color.black.opacity(colorScheme == .dark ? 0.55 : 0.24)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                            showDrawer = false
                        }
                    }
                    .transition(.opacity)

                sidebarDrawer
                    .transition(.move(edge: .leading))
                    .zIndex(2)
            }
        }
        .gesture(
            DragGesture(minimumDistance: 24, coordinateSpace: .local)
                .onEnded { value in
                    if !showDrawer && value.startLocation.x < 34 && value.translation.width > 55 {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                            showDrawer = true
                        }
                    } else if showDrawer && value.translation.width < -55 {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                            showDrawer = false
                        }
                    }
                }
        )
        .sheet(isPresented: $showQuickAdd) {
            IOSQuickAddSheet(store: store, initialProjectId: quickAddProjectId, palette: palette)
                .preferredColorScheme(store.appearanceMode.colorScheme)
                .presentationDetents([.height(235), .medium])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(26)
        }
        .sheet(
            isPresented: Binding(
                get: { store.selectedTask != nil },
                set: { if !$0 { store.selectedTaskId = nil } }
            )
        ) {
            if let task = store.selectedTask {
                IOSTaskDetailSheet(task: task, store: store, palette: palette)
                    .preferredColorScheme(store.appearanceMode.colorScheme)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(26)
            }
        }
        .sheet(isPresented: $store.showConnectionSheet) {
            IOSConnectionSheet(store: store, palette: palette)
                .preferredColorScheme(store.appearanceMode.colorScheme)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(26)
        }
        .alert("New Project", isPresented: $store.showNewProjectSheet) {
            TextField("Project name", text: $newProjectName)
            Button("Cancel", role: .cancel) { newProjectName = "" }
            Button("Create") {
                let name = newProjectName
                newProjectName = ""
                Task { await store.createProject(name: name) }
            }
        }
        .onAppear {
            if !store.hasToken {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    store.showConnectionSheet = true
                }
            }
        }
    }

    // MARK: - Top Craft Header Bar

    private var topCraftBar: some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                    showDrawer = true
                }
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.ink2)
                    .frame(width: 34, height: 34)
                    .craftGlassCircle(palette: palette)
            }
            .buttonStyle(.plain)

            Text(store.currentTitle)
                .font(.system(size: 18, weight: .semibold))
                .tracking(-0.3)
                .foregroundStyle(palette.ink)
                .lineLimit(1)

            Spacer()

            // Subtle VPS status pill → opens Server & Sync Settings
            Button {
                store.showConnectionSheet = true
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 6.5, height: 6.5)
                    Text(statusPillLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.ink2)
                        .lineLimit(1)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6.5)
                .craftGlassCapsule(palette: palette)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var statusDotColor: Color {
        if store.pendingOutboxCount > 0 { return Color.orange }
        switch store.syncStatus {
        case .synced: return palette.green
        case .syncing, .connecting: return palette.todayBlue
        case .error: return palette.overdueRed
        case .disconnected: return palette.ink4
        }
    }

    private var statusPillLabel: String {
        if store.pendingOutboxCount > 0 {
            return "\(store.pendingOutboxCount) queued"
        }
        return store.hasToken ? store.hostDisplayName : "Connect"
    }

    // MARK: - Inline Search Bar

    private var inlineSearchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13))
                .foregroundStyle(palette.ink3)

            TextField("Search tasks, projects, labels…", text: $store.searchQuery)
                .font(.system(size: 14))
                .foregroundStyle(palette.ink)
                .focused($searchFocused)
                .submitLabel(.search)

            Button {
                store.searchQuery = ""
                withAnimation(.easeInOut(duration: 0.16)) {
                    showSearchBar = false
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(palette.ink3)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(palette.sheetPure)
                .shadow(color: palette.controlShadow, radius: 2, y: 1)
                .overlay(Capsule().strokeBorder(palette.controlStroke, lineWidth: 0.6))
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
        .onAppear { searchFocused = true }
    }

    // MARK: - Segmented [ Inbox | Today | Upcoming | All ] Capsule

    private var filterPillBar: some View {
        HStack(spacing: 2) {
            ForEach(TaskFilterTab.allCases) { tab in
                let isActive = store.activeFilter == tab
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        store.activeFilter = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.system(size: 13.5, weight: isActive ? .semibold : .medium))
                        .foregroundStyle(isActive ? palette.ink : palette.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 6)
                        .background(
                            Capsule()
                                .fill(isActive ? palette.pillActive : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .craftGlassCapsule(palette: palette)
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
    }

    // MARK: - Single Floating Curved Craft Sheet

    private var floatingCurvedSheet: some View {
        ZStack(alignment: .bottom) {
            Group {
                if !store.hasToken && store.tasks.isEmpty {
                    emptyConnectState
                } else if store.groupedSections.isEmpty {
                    VStack(spacing: 8) {
                        Text("All clear")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(palette.ink2)
                        Text("Tap + below to add a task.")
                            .font(.system(size: 13.5))
                            .foregroundStyle(palette.ink3)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(store.groupedSections) { group in
                            let isCollapsed = store.collapsedGroupIds.contains(group.id)

                            Section {
                                if !isCollapsed {
                                    ForEach(group.tasks) { task in
                                        IOSTaskRow(
                                            task: task,
                                            projectName: store.projectName(for: task.projectId),
                                            subtaskCount: store.subtasks(for: task.id).count,
                                            palette: palette,
                                            onToggle: { Task { await store.toggleCompletion(task) } },
                                            onSelect: { store.selectedTaskId = task.id }
                                        )
                                        .listRowBackground(Color.clear)
                                        .listRowSeparator(.hidden)
                                        .listRowInsets(EdgeInsets(top: 2, leading: 24, bottom: 2, trailing: 16))
                                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                            Button {
                                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                                Task { await store.toggleCompletion(task) }
                                            } label: {
                                                Label(task.isCompleted ? "Undo" : "Done", systemImage: "checkmark")
                                            }
                                            .tint(palette.todayBlue)
                                        }
                                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                            Button(role: .destructive) {
                                                Task { await store.deleteTask(task) }
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }

                                            Button {
                                                Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.todayYMD)) }
                                            } label: {
                                                Label("Today", systemImage: "sun.max")
                                            }
                                            .tint(palette.todayBlue)
                                        }
                                    }
                                }
                            } header: {
                                groupHeader(group, isCollapsed: isCollapsed)
                                    .textCase(nil)
                                    .listRowInsets(EdgeInsets(top: 10, leading: 18, bottom: 8, trailing: 18))
                            }
                        }

                        // Breathing room above floating bottom dock
                        Color.clear
                            .frame(height: 80)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .refreshable {
                        await store.syncNow()
                    }
                }
            }

            // Floating Bottom Craft Pill Dock (Liquid Glass over scrolling tasks)
            if #available(iOS 26.0, *) {
                GlassEffectContainer(spacing: 10) {
                    floatingBottomDock
                }
                .padding(.bottom, 14)
            } else {
                floatingBottomDock
                    .padding(.bottom, 14)
            }
        }
        .background(palette.sheet)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(palette.sheetStroke, lineWidth: 0.75)
        )
        .shadow(color: palette.sheetShadowNear, radius: 2, x: 0, y: 1)
        .shadow(color: palette.sheetShadowFar, radius: 14, x: 0, y: 4)
    }

    private func groupHeader(_ group: TaskGroupSection, isCollapsed: Bool) -> some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.16)) {
                    store.toggleGroupCollapsed(group.id)
                }
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.ink3)
                        .rotationEffect(.degrees(isCollapsed ? -90 : 0))
                        .frame(width: 14)

                    Image(systemName: group.isInbox ? "tray" : "doc.text")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(palette.ink3)

                    Text(group.title)
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(palette.ink)

                    Text("\(group.tasks.count)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.ink3)
                }
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                quickAddProjectId = group.projectId
                showQuickAdd = true
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(palette.ink4)
                    .padding(4)
            }
            .buttonStyle(.plain)
        }
    }

    private var floatingBottomDock: some View {
        HStack(spacing: 14) {
            Button {
                withAnimation(.easeInOut(duration: 0.16)) {
                    showSearchBar.toggle()
                    if !showSearchBar { store.searchQuery = "" }
                }
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(showSearchBar ? palette.todayBlue : palette.ink2)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                if case .project(let pid) = store.destination {
                    quickAddProjectId = pid
                } else {
                    quickAddProjectId = nil
                }
                showQuickAdd = true
            } label: {
                ZStack {
                    Circle()
                        .fill(palette.plusBg)
                        .frame(width: 44, height: 44)
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(palette.plusInk)
                }
            }
            .buttonStyle(.plain)

            Menu {
                Menu("Appearance") {
                    ForEach(OtisAppearanceMode.allCases) { mode in
                        Button {
                            store.appearanceMode = mode
                        } label: {
                            if store.appearanceMode == mode {
                                Label(mode.rawValue, systemImage: "checkmark")
                            } else {
                                Text(mode.rawValue)
                            }
                        }
                    }
                }
                Toggle("Show Completed", isOn: $store.showCompleted)
                Divider()
                Button("Sync Now") { Task { await store.syncNow() } }
                Button("Server Settings") { store.showConnectionSheet = true }
                Divider()
                Button("Send Feedback") { FractalsFeedback.openMail() }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(palette.ink2)
                    .frame(width: 40, height: 40)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .craftGlassCapsule(palette: palette)
    }

    private var emptyConnectState: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 38, weight: .ultraLight))
                .foregroundStyle(palette.ink3)

            Text("Connect to OpenTodo")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(palette.ink)

            Text("Sign in with an API token from your OpenTodo server\n(Settings → Integrations → API tokens).")
                .font(.system(size: 13.5))
                .foregroundStyle(palette.ink3)
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            Button {
                store.showConnectionSheet = true
            } label: {
                Text("Connect Server")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.plusInk)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(palette.plusBg))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Slide-Over Craft Sidebar Drawer

    private var sidebarDrawer: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .strokeBorder(palette.checkBorder, lineWidth: 1.1)
                        .frame(width: 24, height: 24)
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.ink2)
                }
                Text("Otis")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(palette.ink)
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                        showDrawer = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.ink3)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 14)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 2) {
                        drawerRow("All Tasks", icon: "doc.text", selected: store.destination == .allTasks) {
                            store.destination = .allTasks
                        }
                        drawerRow("Tasks", icon: "checkmark.circle", selected: store.destination == .tasks) {
                            store.destination = .tasks
                        }
                        drawerRow("Upcoming", icon: "calendar", selected: store.destination == .upcoming) {
                            store.destination = .upcoming
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("Projects")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(palette.ink3)
                            Spacer()
                            Button {
                                showDrawer = false
                                store.showNewProjectSheet = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(palette.ink3)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 4)

                        ForEach(store.projects) { proj in
                            drawerRow(
                                proj.name,
                                icon: "folder",
                                iconColor: Color(hexString: proj.color),
                                selected: store.destination == .project(proj.id)
                            ) {
                                store.destination = .project(proj.id)
                            }
                        }
                    }

                    if !store.labels.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Labels")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(palette.ink3)
                                .padding(.horizontal, 10)
                                .padding(.bottom, 4)

                            ForEach(store.labels) { label in
                                drawerRow(
                                    label.name,
                                    icon: "number",
                                    selected: store.destination == .label(label.name)
                                ) {
                                    store.destination = .label(label.name)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 20)
            }

            // Whisper-quiet Fractals Collective footer
            VStack(alignment: .leading, spacing: 5) {
                FractalsLogoView(height: 11)
                    .foregroundStyle(palette.ink3.opacity(0.78))
                Text("© 2026 Fractals Collective.\nMade deliberately small in Singapore.")
                    .font(.system(size: 10.5))
                    .lineSpacing(1.5)
                    .foregroundStyle(palette.ink3.opacity(0.78))
                Button {
                    FractalsFeedback.openMail()
                } label: {
                    Text("Send feedback · \(FractalsFeedback.email)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.ink3)
                }
                .buttonStyle(.plain)
                .padding(.top, 1)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(width: 286)
        .frame(maxHeight: .infinity)
        .background(palette.frame.ignoresSafeArea())
        .shadow(color: Color.black.opacity(0.24), radius: 22, x: 8, y: 0)
    }

    private func drawerRow(
        _ title: String,
        icon: String,
        iconColor: Color? = nil,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                showDrawer = false
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(iconColor ?? (selected ? palette.ink : palette.ink3))
                    .frame(width: 22)
                Text(title)
                    .font(.system(size: 14.5, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? palette.ink : palette.ink2)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(selected ? palette.navActive : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Touch-Optimized Borderless Craft Task Row

private struct IOSTaskRow: View {
    let task: OTTask
    let projectName: String
    let subtaskCount: Int
    let palette: CraftPalette
    let onToggle: () -> Void
    let onSelect: () -> Void

    private var dateColor: Color {
        guard let due = task.due else { return palette.ink3 }
        if due.isOverdue { return palette.overdueRed }
        if due.isToday { return palette.todayBlue }
        return palette.ink3
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            CraftCheckbox(
                isChecked: task.isCompleted,
                priority: task.priority,
                palette: palette,
                size: 19,
                cornerRadius: 5.5,
                action: onToggle
            )
            .padding(.top, 1.5)

            VStack(alignment: .leading, spacing: 3) {
                Text(OTLinkHelper.attributedText(
                    task.title.isEmpty ? "Untitled task" : task.title,
                    linkColor: palette.todayBlue
                ))
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(task.isCompleted ? palette.ink3 : palette.ink)
                    .tint(palette.todayBlue)
                    .strikethrough(task.isCompleted, color: palette.ink3)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text(task.due?.displayLabel ?? "Someday")
                        .font(.system(size: 12.5, weight: (task.due?.isToday == true || task.due?.isOverdue == true) ? .medium : .regular))
                        .foregroundStyle(dateColor)

                    Text(projectName)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(palette.ink3)

                    if subtaskCount > 0 {
                        Text("\(subtaskCount) subtasks")
                            .font(.system(size: 12.5))
                            .foregroundStyle(palette.ink3)
                    }

                    let noteLinks = OTLinkHelper.extractLinks(from: task.description)
                    if let firstLink = noteLinks.first {
                        Link(destination: firstLink.url) {
                            HStack(spacing: 3) {
                                Image(systemName: "link")
                                    .font(.system(size: 11, weight: .medium))
                                Text(noteLinks.count > 1 ? "\(firstLink.label) +\(noteLinks.count - 1)" : firstLink.label)
                                    .font(.system(size: 12, weight: .medium))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(palette.todayBlue)
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(task.labels.prefix(2), id: \.self) { label in
                        Text("#\(label)")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.todayBlue.opacity(0.9))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
    }
}
