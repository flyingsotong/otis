import SwiftUI

struct ContentView: View {
    @Bindable var store: TodoStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var sidebarVisible: Bool = true
    @State private var newTaskDraft: String = ""
    @State private var newProjectName: String = ""
    @FocusState private var quickAddFocused: Bool
    @FocusState private var searchFocused: Bool

    private var palette: CraftPalette {
        CraftPalette(isDark: colorScheme == .dark)
    }

    var body: some View {
        HStack(spacing: 0) {
            if sidebarVisible {
                sidebarView
                    .frame(width: 224)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            // Right side: seamless frame tab strip + single inset floating curved sheet
            VStack(spacing: 0) {
                floatingTabStrip
                floatingCurvedSheet
                    .padding(.trailing, 10)
                    .padding(.bottom, 10)
                    .padding(.leading, sidebarVisible ? 0 : 10)
            }
        }
        .background {
            ZStack {
                Rectangle()
                    .fill(.ultraThinMaterial)
                palette.frame.opacity(colorScheme == .dark ? 0.52 : 0.45)
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $store.showConnectionSheet) {
            ConnectionSheetView(store: store, palette: palette)
        }
        .sheet(isPresented: $store.showNewProjectSheet) {
            newProjectSheet
        }
        .onAppear {
            if !store.hasToken {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    store.showConnectionSheet = true
                }
            }
        }
    }

    // MARK: - Craft Seamless Sidebar (no vertical divider line)

    private var sidebarView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top bar aligned with traffic lights (exact 44pt unified height)
            HStack {
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        sidebarVisible.toggle()
                    }
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(palette.ink3)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Toggle Sidebar")
            }
            .padding(.trailing, 10)
            .frame(height: 44)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Account + Quick New Task
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .strokeBorder(palette.checkBorder, lineWidth: 1)
                                    .frame(width: 18, height: 18)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(palette.ink2)
                            }
                            .frame(width: 18)
                            Text("Otis")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(palette.ink)
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)

                        sidebarButton(
                            title: "New Task",
                            icon: "square.and.pencil",
                            isSelected: false
                        ) {
                            store.quickAddGroupId = store.groupedSections.first?.id ?? "inbox"
                            quickAddFocused = true
                        }
                    }

                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 1)
                        .padding(.horizontal, 8)

                    // Core Smart Views
                    VStack(alignment: .leading, spacing: 2) {
                        sidebarButton(
                            title: "All Tasks",
                            icon: "doc.text",
                            isSelected: store.destination == .allTasks
                        ) {
                            store.destination = .allTasks
                        }

                        sidebarButton(
                            title: "Tasks",
                            icon: "checkmark.circle",
                            isSelected: store.destination == .tasks
                        ) {
                            store.destination = .tasks
                        }

                        sidebarButton(
                            title: "Upcoming",
                            icon: "calendar",
                            isSelected: store.destination == .upcoming
                        ) {
                            store.destination = .upcoming
                        }
                    }

                    // Projects Section
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("Projects")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(palette.ink3)
                            Spacer()
                            Button {
                                store.showNewProjectSheet = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(palette.ink3)
                            }
                            .buttonStyle(.plain)
                            .help("New Project")
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 3)

                        if store.projects.isEmpty {
                            Text(store.hasToken ? "No projects yet" : "Connect to load projects")
                                .font(.system(size: 12))
                                .foregroundStyle(palette.ink3)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                        } else {
                            ForEach(store.projects) { proj in
                                let isSelected = store.destination == .project(proj.id)
                                let tint = Color(hexString: proj.color)
                                sidebarButton(
                                    title: proj.name,
                                    icon: "folder",
                                    iconColor: tint,
                                    isSelected: isSelected,
                                    showDisclosure: true
                                ) {
                                    store.destination = .project(proj.id)
                                }
                            }
                        }
                    }

                    // Labels Section
                    if !store.labels.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Labels")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(palette.ink3)
                                .padding(.horizontal, 8)
                                .padding(.bottom, 3)

                            ForEach(store.labels) { label in
                                let isSelected = store.destination == .label(label.name)
                                Button {
                                    store.destination = .label(label.name)
                                } label: {
                                    HStack(spacing: 8) {
                                        Text("#")
                                            .font(.system(size: 13, weight: .regular))
                                            .foregroundStyle(palette.ink3)
                                            .frame(width: 18)
                                        Text(label.name)
                                            .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                                            .foregroundStyle(isSelected ? palette.ink : palette.ink2)
                                            .lineLimit(1)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(isSelected ? palette.navActive : Color.clear)
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.top, 4)
                .padding(.bottom, 12)
            }

            // Whisper-quiet Fractals Collective footer
            VStack(alignment: .leading, spacing: 5) {
                FractalsLogoView(height: 10)
                    .foregroundStyle(palette.ink3.opacity(0.75))
                Text("© 2026 Fractals Collective.\nMade deliberately small in Singapore.")
                    .font(.system(size: 10))
                    .lineSpacing(1.5)
                    .foregroundStyle(palette.ink3.opacity(0.75))
                Button {
                    FractalsFeedback.openMail()
                } label: {
                    Text("Send feedback · \(FractalsFeedback.email)")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.ink3)
                }
                .buttonStyle(.plain)
                .padding(.top, 1)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
            .padding(.top, 6)
        }
    }

    private func sidebarButton(
        title: String,
        icon: String,
        iconColor: Color? = nil,
        isSelected: Bool,
        showDisclosure: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if showDisclosure {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundStyle(palette.ink4)
                        .frame(width: 8)
                        .padding(.trailing, -4)
                }
                Image(systemName: icon)
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundStyle(iconColor ?? (isSelected ? palette.ink : palette.ink3))
                    .frame(width: 18)
                Text(title)
                    .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? palette.ink : palette.ink2)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? palette.navActive : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Top Floating Tab Strip (exact Craft pill style)

    private var floatingTabStrip: some View {
        HStack(spacing: 8) {
            if !sidebarVisible {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        sidebarVisible = true
                    }
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13.5))
                        .foregroundStyle(palette.ink3)
                        .padding(.leading, 72)
                }
                .buttonStyle(.plain)
            }

            // Floating Liquid Glass tab pill
            HStack(spacing: 7) {
                Image(systemName: tabIcon)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(palette.ink2)
                Text(store.currentTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.ink)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5.5)
            .craftGlassCapsule(palette: palette)

            Button {
                store.quickAddGroupId = store.groupedSections.first?.id ?? "inbox"
                quickAddFocused = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(palette.ink3)
                    .frame(width: 24, height: 24)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("New Task (⌘N)")

            Spacer()

            // Subtle VPS status trigger → opens server settings
            Button {
                store.showConnectionSheet = true
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 6, height: 6)
                    Text(store.hasToken ? store.hostDisplayName : "Connect VPS")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.ink2)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .craftGlassCapsule(palette: palette)
            }
            .buttonStyle(.plain)
            .help("Server & Sync Settings (⌘,)")
        }
        .padding(.leading, sidebarVisible ? 2 : 10)
        .padding(.trailing, 14)
        .frame(height: 44)
    }

    private var tabIcon: String {
        switch store.destination {
        case .allTasks: return "doc.text"
        case .tasks: return "checkmark.circle"
        case .upcoming: return "calendar"
        case .project: return "folder"
        case .label: return "number"
        }
    }

    private var statusDotColor: Color {
        switch store.syncStatus {
        case .synced: return palette.green
        case .syncing, .connecting: return palette.todayBlue
        case .error: return palette.overdueRed
        case .disconnected: return palette.ink4
        }
    }

    // MARK: - Single Floating Curved Craft Sheet

    private var floatingCurvedSheet: some View {
        HStack(spacing: 0) {
            ZStack(alignment: .top) {
                sheetBody

                // Floating Liquid Glass header bar riding above the scrolling task stream
                sheetHeaderBar
            }
            .overlay(alignment: .bottom) {
                LinearGradient(
                    colors: [palette.sheet.opacity(0), palette.sheet.opacity(0.92), palette.sheet],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 28)
                .allowsHitTesting(false)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Quiet slide-over task inspector inside the sheet's right curve
            if let task = store.selectedTask {
                Rectangle()
                    .fill(palette.hairline)
                    .frame(width: 1)

                TaskInspectorView(task: task, store: store, palette: palette)
                    .frame(width: 310)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .background(palette.sheet)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(palette.sheetStroke, lineWidth: 0.75)
        )
        .shadow(color: palette.sheetShadowNear, radius: 2, x: 0, y: 1)
        .shadow(color: palette.sheetShadowFar, radius: 14, x: 0, y: 5)
    }

    // MARK: - Sheet Top Header Bar

    private var sheetHeaderBar: some View {
        HStack(spacing: 10) {
            // Craft charcoal + circle button + view title
            Button {
                store.quickAddGroupId = store.groupedSections.first?.id ?? "inbox"
                quickAddFocused = true
            } label: {
                ZStack {
                    Circle()
                        .fill(palette.plusBg)
                        .frame(width: 22, height: 22)
                    Image(systemName: "plus")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.plusInk)
                }
            }
            .buttonStyle(.plain)
            .help("Add Task (⌘N)")

            Text(store.currentTitle)
                .font(.system(size: 15, weight: .semibold))
                .tracking(-0.2)
                .foregroundStyle(palette.ink)

            Spacer()

            if #available(macOS 26.0, *) {
                GlassEffectContainer(spacing: 8) {
                    toolbarControlsRow
                }
            } else {
                toolbarControlsRow
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 54)
    }

    @ViewBuilder
    private var toolbarControlsRow: some View {
        HStack(spacing: 8) {
            // Floating [ Inbox | Today | Upcoming | All ] pill (exact 28pt height)
            if store.destination == .tasks {
                HStack(spacing: 1) {
                    ForEach(TaskFilterTab.allCases) { tab in
                        let isActive = store.activeFilter == tab
                        Button {
                            withAnimation(.easeInOut(duration: 0.14)) {
                                store.activeFilter = tab
                            }
                        } label: {
                            Text(tab.rawValue)
                                .font(.system(size: 12.5, weight: isActive ? .semibold : .medium))
                                .foregroundStyle(isActive ? palette.ink : palette.ink2)
                                .padding(.horizontal, 10)
                                .frame(height: 24)
                                .background(
                                    Capsule()
                                        .fill(isActive ? palette.pillActive : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .frame(height: 28)
                .craftGlassCapsule(palette: palette)
            }

            // Density toggle capsule (exact 28pt height)
            HStack(spacing: 1) {
                Button {
                    store.isCompactDensity = false
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.ink2)
                        .frame(width: 26, height: 24)
                        .background(Capsule().fill(!store.isCompactDensity ? palette.pillActive : Color.clear))
                }
                .buttonStyle(.plain)
                .help("Comfortable rows")

                Button {
                    store.isCompactDensity = true
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.ink2)
                        .frame(width: 26, height: 24)
                        .background(Capsule().fill(store.isCompactDensity ? palette.pillActive : Color.clear))
                }
                .buttonStyle(.plain)
                .help("Compact rows")
            }
            .padding(2)
            .frame(height: 28)
            .craftGlassCapsule(palette: palette)

            // Options menu capsule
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
                Button("Sync Now") {
                    Task { await store.syncNow() }
                }
                Button("Server Connection…") {
                    store.showConnectionSheet = true
                }
                Divider()
                Button("Send Feedback…") {
                    FractalsFeedback.openMail()
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(palette.ink2)
                    .frame(width: 28, height: 28)
                    .craftGlassCircle(palette: palette)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 28, height: 28)

            // Search capsule
            if store.isSearchExpanded {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.ink3)
                    TextField("Search…", text: $store.searchQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .frame(width: 140)
                        .focused($searchFocused)
                    Button {
                        store.searchQuery = ""
                        store.isSearchExpanded = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.ink3)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .frame(height: 28)
                .craftGlassCapsule(palette: palette)
                .onAppear { searchFocused = true }
            } else {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        store.isSearchExpanded = true
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 12, weight: .medium))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(palette.ink3)
                    }
                    .foregroundStyle(palette.ink2)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .craftGlassCapsule(palette: palette)
                }
                .buttonStyle(.plain)
                .help("Search (⌘K)")
            }
        }
    }

    private var floatingControlPill: some View {
        Capsule()
            .fill(palette.sheetPure)
            .shadow(color: palette.controlShadow, radius: 2, x: 0, y: 1)
            .overlay(Capsule().strokeBorder(palette.controlStroke, lineWidth: 0.6))
    }

    // MARK: - Open Borderless Task Stream

    @ViewBuilder
    private var sheetBody: some View {
        if !store.hasToken && store.tasks.isEmpty {
            emptyConnectState
        } else {
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 26) {
                    if let err = store.lastError {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundStyle(palette.overdueRed)
                            Text(err)
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.ink2)
                            Spacer()
                            Button("Settings") { store.showConnectionSheet = true }
                                .font(.system(size: 12, weight: .medium))
                                .buttonStyle(.plain)
                                .foregroundStyle(palette.todayBlue)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(palette.pillBg)
                        )
                    }

                    if store.groupedSections.isEmpty {
                        VStack(spacing: 8) {
                            Text("All clear")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(palette.ink2)
                            Text("Press ⌘N or click + to add a task.")
                                .font(.system(size: 13))
                                .foregroundStyle(palette.ink3)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                    } else {
                        ForEach(store.groupedSections) { group in
                            taskGroupView(group)
                        }
                    }
                }
                .frame(maxWidth: 680, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 36)
                .padding(.top, 64)
                .padding(.bottom, 52)
            }
        }
    }

    private func taskGroupView(_ group: TaskGroupSection) -> some View {
        let isCollapsed = store.collapsedGroupIds.contains(group.id)

        return VStack(alignment: .leading, spacing: 4) {
            // Craft collapsible group header: ⌄ 📥 Inbox ···    (+)
            HStack(spacing: 7) {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        store.toggleGroupCollapsed(group.id)
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(palette.ink3)
                            .rotationEffect(.degrees(isCollapsed ? -90 : 0))
                            .frame(width: 12)

                        Image(systemName: group.isInbox ? "tray" : "doc.text")
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundStyle(palette.ink3)

                        Text(group.title)
                            .font(.system(size: 14, weight: .semibold))
                            .tracking(-0.15)
                            .foregroundStyle(palette.ink)

                        Text("\(group.tasks.count)")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.ink3)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    store.quickAddGroupId = group.id
                    newTaskDraft = ""
                    quickAddFocused = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(palette.ink4)
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)
                .help("Add task to \(group.title)")
            }
            .padding(.trailing, 8)
            .padding(.vertical, 8)

            // Inline Quick Add input (checkbox aligned at exact 19pt with group icon)
            if store.quickAddGroupId == group.id {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                        .strokeBorder(palette.checkBorder, lineWidth: 1.3)
                        .frame(width: 15, height: 15)

                    TextField("New task… press Return to save", text: $newTaskDraft)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13.5))
                        .foregroundStyle(palette.ink)
                        .focused($quickAddFocused)
                        .onSubmit {
                            let title = newTaskDraft
                            newTaskDraft = ""
                            store.quickAddGroupId = nil
                            Task {
                                await store.createTask(title: title, projectId: group.projectId)
                            }
                        }
                        .onExitCommand {
                            newTaskDraft = ""
                            store.quickAddGroupId = nil
                        }

                    Button("Cancel") {
                        newTaskDraft = ""
                        store.quickAddGroupId = nil
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(palette.ink3)
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(palette.sheetPure)
                        .shadow(color: palette.controlShadow, radius: 2, y: 1)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(palette.controlStroke, lineWidth: 0.6)
                        )
                )
                .padding(.leading, 11)
                .padding(.vertical, 4)
            }

            if !isCollapsed {
                VStack(alignment: .leading, spacing: store.isCompactDensity ? 1 : 3) {
                    ForEach(group.tasks) { task in
                        TaskRowView(
                            task: task,
                            projectName: store.projectName(for: task.projectId),
                            subtaskCount: store.subtasks(for: task.id).count,
                            isSelected: store.selectedTaskId == task.id,
                            isCompact: store.isCompactDensity,
                            palette: palette,
                            onToggle: { Task { await store.toggleCompletion(task) } },
                            onSelect: {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    store.selectedTaskId = (store.selectedTaskId == task.id) ? nil : task.id
                                }
                            },
                            onSetToday: {
                                Task { await store.updateTask(id: task.id, dueDate: .some(OTDateHelper.todayYMD)) }
                            },
                            onDelete: {
                                Task { await store.deleteTask(task) }
                            }
                        )
                    }
                }
                .padding(.leading, 11)
            }
        }
    }

    private var emptyConnectState: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 34, weight: .ultraLight))
                .foregroundStyle(palette.ink3)

            Text("Connect Otis to OpenTodo")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(palette.ink)

            Text("Sign in with an API token from your OpenTodo server\n(Settings → Integrations → API tokens) to sync your tasks live.")
                .font(.system(size: 13))
                .foregroundStyle(palette.ink3)
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            Button {
                store.showConnectionSheet = true
            } label: {
                Text("Connect to Server")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(palette.plusInk)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(palette.plusBg))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }

    private var newProjectSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("New Project")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.ink)

            TextField("Project name", text: $newProjectName)
                .textFieldStyle(.roundedBorder)
                .onSubmit { submitNewProject() }

            HStack {
                Spacer()
                Button("Cancel") {
                    newProjectName = ""
                    store.showNewProjectSheet = false
                }
                Button("Create") { submitNewProject() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(newProjectName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 320)
    }

    private func submitNewProject() {
        let name = newProjectName
        newProjectName = ""
        store.showNewProjectSheet = false
        Task { await store.createProject(name: name) }
    }
}

// MARK: - Borderless Craft Task Row

private struct TaskRowView: View {
    let task: OTTask
    let projectName: String
    let subtaskCount: Int
    let isSelected: Bool
    let isCompact: Bool
    let palette: CraftPalette
    let onToggle: () -> Void
    let onSelect: () -> Void
    let onSetToday: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    private var dateColor: Color {
        guard let due = task.due else { return palette.ink3 }
        if due.isOverdue { return palette.overdueRed }
        if due.isToday { return palette.todayBlue }
        return palette.ink3
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            CraftCheckbox(
                isChecked: task.isCompleted,
                priority: task.priority,
                palette: palette,
                action: onToggle
            )
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2.5) {
                Text(OTLinkHelper.attributedText(
                    task.title.isEmpty ? "Untitled task" : task.title,
                    linkColor: palette.todayBlue
                ))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(task.isCompleted ? palette.ink3 : palette.ink)
                    .tint(palette.todayBlue)
                    .strikethrough(task.isCompleted, color: palette.ink3)
                    .lineLimit(2)

                if !isCompact {
                    HStack(spacing: 8) {
                        if let due = task.due {
                            Text(due.displayLabel)
                                .font(.system(size: 12, weight: (due.isToday || due.isOverdue) ? .medium : .regular))
                                .foregroundStyle(dateColor)
                        } else {
                            Text("Someday")
                                .font(.system(size: 12))
                                .foregroundStyle(palette.ink3)
                        }

                        Text(projectName)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(palette.ink3)

                        if subtaskCount > 0 {
                            Text("\(subtaskCount) subtasks")
                                .font(.system(size: 12))
                                .foregroundStyle(palette.ink3)
                        }

                        let noteLinks = OTLinkHelper.extractLinks(from: task.description)
                        if let firstLink = noteLinks.first {
                            Link(destination: firstLink.url) {
                                HStack(spacing: 3) {
                                    Image(systemName: "link")
                                        .font(.system(size: 10.5, weight: .medium))
                                    Text(noteLinks.count > 1 ? "\(firstLink.label) +\(noteLinks.count - 1)" : firstLink.label)
                                        .font(.system(size: 11.5, weight: .medium))
                                        .lineLimit(1)
                                }
                                .foregroundStyle(palette.todayBlue)
                            }
                            .buttonStyle(.plain)
                        }

                        ForEach(task.labels.prefix(2), id: \.self) { label in
                            Text("#\(label)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(palette.todayBlue.opacity(0.85))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Ghost hover ··· action
            if isHovering || isSelected {
                Menu {
                    Button(task.isCompleted ? "Mark Incomplete" : "Complete", action: onToggle)
                    Button("Schedule for Today", action: onSetToday)
                    Divider()
                    Button("Delete Task", role: .destructive, action: onDelete)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 14))
                        .foregroundStyle(palette.ink4)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .frame(width: 20, height: 20)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, isCompact ? 5.5 : 7.5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? palette.navActive : (isHovering ? palette.navHover : Color.clear))
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .onHover { isHovering = $0 }
    }
}
