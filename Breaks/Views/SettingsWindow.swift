//
//  SettingsWindow.swift
//  Breaks
//
//  Native macOS Settings window.
//

import SwiftUI
import AppKit

struct SettingsWindow: View {
    @ObservedObject var timer: BreakTimer
    @ObservedObject var hotkeyManager: HotkeyManager
    @State private var selection: Category = .general

    enum Category: String, CaseIterable, Identifiable, Hashable {
        case general, appearance, shortcuts, projects, misc
        var id: String { rawValue }
        var title: String {
            switch self {
            case .general: return "通用"
            case .appearance: return "外观"
            case .shortcuts: return "快捷键"
            case .projects: return "项目"
            case .misc: return "更多"
            }
        }
        var icon: String {
            switch self {
            case .general: return "gearshape"
            case .appearance: return "paintbrush"
            case .shortcuts: return "command"
            case .projects: return "folder"
            case .misc: return "ellipsis.circle"
            }
        }
        var tint: Color {
            switch self {
            case .general: return .gray
            case .appearance: return .pink
            case .shortcuts: return .orange
            case .projects: return .blue
            case .misc: return .gray
            }
        }
        var caption: String {
            switch self {
            case .general: return "计时时长与循环"
            case .appearance: return "窗口、颜色与主题"
            case .shortcuts: return "全局快捷键"
            case .projects: return "按项目记录专注时间"
            case .misc: return "离开检测、日历、提示音等"
            }
        }
    }

    private struct Group: Identifiable {
        let id: String
        let title: String
        let items: [Category]
    }

    private static let groups: [Group] = [
        Group(id: "setup", title: "基本设置",
              items: [.general, .appearance, .shortcuts]),
        Group(id: "more", title: "更多",
              items: [.projects, .misc])
    ]

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                SidebarHeader()
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 18, leading: 0, bottom: 10, trailing: 14))

                ForEach(Self.groups) { group in
                    Section(group.title) {
                        ForEach(group.items) { category in
                            SidebarRow(category: category)
                                .tag(category)
                                .listRowSeparator(.hidden)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                SidebarFooter()
            }
            .navigationSplitViewColumnWidth(min: 215, ideal: 230, max: 280)
        } detail: {
            DetailPage(category: selection) {
                detailContent(for: selection)
            }
            .id(selection)
            .frame(minWidth: 540, idealWidth: 600, maxWidth: .infinity, maxHeight: .infinity)
            .navigationSplitViewColumnWidth(min: 540, ideal: 600)
        }
        .frame(minHeight: 520, idealHeight: 600)
        .tint(timer.settings.accentColor)
        .background(SettingsWindowChrome())
        .onAppear {
            timer.settings.refreshLaunchAtLoginStatus()
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
        }
        .onDisappear {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    @ViewBuilder
    private func detailContent(for category: Category) -> some View {
        switch category {
        case .general:
            GeneralTab(settings: timer.settings)
        case .appearance:
            AppearanceTab(settings: timer.settings)
        case .shortcuts:
            ShortcutsTab(settings: timer.settings, hotkeyManager: hotkeyManager)
        case .projects:
            ProjectsTab(projects: timer.projects)
        case .misc:
            MiscTab(
                settings: timer.settings,
                library: timer.suggestions,
                calendar: timer.calendarExporter,
                journal: timer.journal,
                projects: timer.projects
            )
        }
    }
}

// MARK: - Window Chrome

private struct SettingsWindowChrome: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        DispatchQueue.main.async { configure(v.window) }
        return v
    }
    func updateNSView(_ v: NSView, context: Context) {
        DispatchQueue.main.async { configure(v.window) }
    }
    private func configure(_ window: NSWindow?) {
        guard let window else { return }
        window.title = "Breaks 设置"
        window.titleVisibility = .hidden
        window.toolbarStyle = .unifiedCompact
        window.titlebarAppearsTransparent = false
        window.styleMask.insert(.fullSizeContentView)
        window.titlebarSeparatorStyle = .automatic
        if window.toolbar == nil {
            window.toolbar = NSToolbar()
        }
        if let svc = findSplitVC(window.contentViewController) {
            for item in svc.splitViewItems {
                item.titlebarSeparatorStyle = .none
            }
        }
    }

    private func findSplitVC(_ vc: NSViewController?) -> NSSplitViewController? {
        guard let vc else { return nil }
        if let s = vc as? NSSplitViewController { return s }
        for child in vc.children {
            if let s = findSplitVC(child) { return s }
        }
        return nil
    }
}

// MARK: - Detail Page

private struct DetailPage<Content: View>: View {
    let category: SettingsWindow.Category
    @ViewBuilder var content: Content

    var body: some View {
        Form {
            Section {
                EmptyView()
            } header: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(category.title)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.primary)
                        .textCase(nil)
                    Text(category.caption)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .textCase(nil)
                }
                .padding(.top, 2)
                .padding(.bottom, 18)
            }

            content
        }
        .formStyle(.grouped)
    }
}

// MARK: - Sidebar Header

private struct SidebarHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Breaks 中文版")
                .font(.system(size: 22, weight: .bold))
            Text("设置")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Sidebar Footer

private struct SidebarFooter: View {
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider().opacity(0.5)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 26, height: 26)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Breaks 中文版")
                            .font(.system(size: 12, weight: .semibold))
                        Text("版本 \(version)")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                HStack(spacing: 4) {
                    FooterIconButton(symbol: "info.circle", help: "关于 Breaks") {
                        showAbout()
                    }
                    FooterIconButton(symbol: "questionmark.circle", help: "帮助") {
                        if let url = URL(string: "https://github.com/gjinprelvukaj/breaks") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    FooterIconButton(symbol: "envelope", help: "发送反馈") {
                        if let url = URL(string: "mailto:gjinp@7studios.co?subject=Breaks%20feedback") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    Spacer()
                    Button {
                        NSApp.terminate(nil)
                    } label: {
                        Text("退出")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                Capsule().fill(Color.primary.opacity(0.06))
                            )
                    }
                    .buttonStyle(.plain)
                    .help("退出 Breaks (⌘Q)")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private func showAbout() {
        let credits = NSMutableAttributedString(
            string: "常驻菜单栏的番茄钟 · 简体中文版\n\n",
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.labelColor
            ]
        )
        credits.append(NSAttributedString(
            string: "原作者 Gjin Prelvukaj",
            attributes: [
                .font: NSFont.systemFont(ofSize: 11, weight: .medium),
                .foregroundColor: NSColor.secondaryLabelColor
            ]
        ))
        NSApp.orderFrontStandardAboutPanel(options: [
            NSApplication.AboutPanelOptionKey.credits: credits,
            NSApplication.AboutPanelOptionKey(rawValue: "Copyright"): "© 2026 Gjin Prelvukaj"
        ])
        NSApp.activate(ignoringOtherApps: true)
    }
}

private struct FooterIconButton: View {
    let symbol: String
    let help: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .frame(width: 24, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color.primary.opacity(hovering ? 0.08 : 0))
                )
        }
        .buttonStyle(.plain)
        .help(help)
        .onHover { hovering = $0 }
    }
}

// MARK: - Sidebar Row

private struct SidebarRow: View {
    let category: SettingsWindow.Category
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: category.icon)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22)
            Text(category.title)
                .font(.system(size: 13))
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.primary.opacity(hovering ? 0.06 : 0))
        )
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }
}

// MARK: - General

private struct GeneralTab: View {
    @ObservedObject var settings: TimerSettings

    var body: some View {
        Group {
            Section("计时时长") {
                MinuteRow(label: "专注",        value: $settings.workMinutes,  range: 1...90)
                MinuteRow(label: "短休息", value: $settings.shortMinutes, range: 1...30)
                MinuteRow(label: "长休息",  value: $settings.longMinutes,  range: 1...60)
                HStack(spacing: 6) {
                    ForEach(DurationPreset.all) { preset in
                        DurationPresetButton(
                            preset: preset,
                            selected: isSelected(preset),
                            accentColor: settings.accentColor
                        ) {
                            settings.applyPreset(preset)
                        }
                    }
                }
            }

            Section("循环") {
                Toggle("自动开始下一阶段", isOn: $settings.autoCycle)
                    .toggleStyle(.switch)
                MinuteRow(label: "每轮专注次数",
                          value: $settings.sessionsPerCycle,
                          range: 2...8,
                          suffix: "")
            }

            Section("连续专注") {
                MinuteRow(label: "每周休息天数",
                          value: $settings.pauseDaysPerWeek,
                          range: 0...3,
                          suffix: "天")
                Text("休息日不扣天数。超出每周休息额度后，每中断一天，连续专注天数减一。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func isSelected(_ preset: DurationPreset) -> Bool {
        settings.workMinutes == preset.workMinutes &&
        settings.shortMinutes == preset.shortMinutes &&
        settings.longMinutes == preset.longMinutes &&
        settings.sessionsPerCycle == preset.sessionsPerCycle
    }
}

// MARK: - Appearance

private struct AppearanceTab: View {
    @ObservedObject var settings: TimerSettings

    var body: some View {
        Group {
            Section("窗口") {
                Toggle("沉浸模式（计时期间菜单栏只显示图标）", isOn: $settings.flowMode)
                    .toggleStyle(.switch)
                Toggle("登录时自动启动", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.setLaunchAtLogin($0) }
                ))
                .toggleStyle(.switch)
                if let loginItemError = settings.loginItemError {
                    Text(loginItemError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("颜色") {
                HStack {
                    Text("主题色")
                    Spacer()
                    ColorPicker("", selection: Binding(
                        get: { settings.accentColor },
                        set: { settings.setAccentColor($0) }
                    ), supportsOpacity: false)
                    .labelsHidden()
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(settings.accentColor)
                        .frame(width: 24, height: 18)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1)
                        )
                }
            }
        }
    }
}

// MARK: - Shortcuts

private struct ShortcutsTab: View {
    @ObservedObject var settings: TimerSettings
    @ObservedObject var hotkeyManager: HotkeyManager

    var body: some View {
        Section("全局快捷键") {
            ForEach(HotkeyAction.allCases) { action in
                HotkeyEditorRow(
                    action: action,
                    keyCode: hotkeyKeyBinding(for: action),
                    modifiers: hotkeyModifierBinding(for: action)
                )
                .onChange(of: hotkeyKeyValue(for: action)) { _ in
                    hotkeyManager.reloadHotkeys(settings: settings)
                }
                .onChange(of: hotkeyModifierValue(for: action)) { _ in
                    hotkeyManager.reloadHotkeys(settings: settings)
                }
            }
        }
    }

    private func hotkeyKeyBinding(for action: HotkeyAction) -> Binding<Int> {
        Binding(
            get: { hotkeyKeyValue(for: action) },
            set: { settings.setHotkey(action, keyCode: $0) }
        )
    }

    private func hotkeyModifierBinding(for action: HotkeyAction) -> Binding<Int> {
        Binding(
            get: { hotkeyModifierValue(for: action) },
            set: { settings.setHotkey(action, modifiers: $0) }
        )
    }

    private func hotkeyKeyValue(for action: HotkeyAction) -> Int {
        switch action {
        case .startPause: return settings.startHotkeyKeyCode
        case .skip: return settings.skipHotkeyKeyCode
        case .resetCycle: return settings.resetHotkeyKeyCode
        }
    }

    private func hotkeyModifierValue(for action: HotkeyAction) -> Int {
        switch action {
        case .startPause: return settings.startHotkeyModifiers
        case .skip: return settings.skipHotkeyModifiers
        case .resetCycle: return settings.resetHotkeyModifiers
        }
    }
}

// MARK: - Projects

private struct ProjectsTab: View {
    @ObservedObject var projects: FocusProjectLibrary

    var body: some View {
        Section {
            if projects.projects.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "square.stack.3d.up")
                        .font(.system(size: 26, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text("还没有项目")
                        .font(.system(size: 13, weight: .medium))
                    Text("为每次专注选择项目，就能在每周回顾中查看各项目的用时。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .listRowBackground(Color.clear)
            } else {
                VStack(spacing: 8) {
                    ForEach(projects.projects) { project in
                        ProjectCard(
                            project: project,
                            onChange: { projects.update($0) },
                            onDelete: { projects.remove(project.id) },
                            onDuplicate: { projects.duplicate(project.id) }
                        )
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        } header: {
            HStack {
                Text("项目")
                Spacer()
                Button {
                    _ = projects.add(name: "新项目")
                } label: {
                    Label("添加", systemImage: "plus")
                        .labelStyle(.titleAndIcon)
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.borderless)
                .textCase(nil)
            }
        } footer: {
            Text("已归档的项目仍计入统计，但不再出现在项目选择列表中。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Misc

private struct MiscTab: View {
    @ObservedObject var settings: TimerSettings
    @ObservedObject var library: BreakSuggestionLibrary
    @ObservedObject var calendar: CalendarExporter
    @ObservedObject var journal: FocusJournal
    @ObservedObject var projects: FocusProjectLibrary
    @StateObject private var permissions = NotificationPermissions()

    var body: some View {
        Group {
            Section("离开检测") {
                Toggle("离开电脑时自动暂停", isOn: $settings.idleDetectionEnabled)
                    .toggleStyle(.switch)
                MinuteRow(label: "离开多久后暂停",
                          value: $settings.idleThresholdMinutes,
                          range: 1...30,
                          suffix: "分钟")
            }

            Section("日历导出") {
                Toggle("将已完成的专注时段写入日历", isOn: Binding(
                    get: { settings.calendarExportEnabled },
                    set: { newValue in
                        if newValue {
                            Task {
                                let granted = await calendar.requestAccess()
                                await MainActor.run {
                                    settings.calendarExportEnabled = granted
                                }
                            }
                        } else {
                            settings.calendarExportEnabled = false
                        }
                    }
                ))
                .toggleStyle(.switch)
                .disabled(calendar.authState == .denied)

                if calendar.authState == .denied {
                    Text("无法访问日历。请在“系统设置”→“隐私与安全性”→“日历”中允许访问。")
                        .font(.caption2)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if settings.calendarExportEnabled,
                   (calendar.authState == .granted || calendar.authState == .writeOnly) {
                    if calendar.availableCalendars.isEmpty {
                        Text("未找到可写入的日历，将使用默认日历。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else {
                        HStack {
                            Text("日历")
                            Spacer()
                            Picker("", selection: $settings.calendarExportIdentifier) {
                                Text("默认").tag("")
                                ForEach(calendar.availableCalendars, id: \.id) { cal in
                                    Text(cal.title).tag(cal.id)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: 220)
                        }
                    }
                }
                if let err = calendar.lastError {
                    Text(err)
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
            }

            Section("休息建议") {
                ForEach(library.suggestions) { s in
                    BreakSuggestionEditorRow(
                        suggestion: s,
                        accentColor: settings.accentColor,
                        onChange: { library.update($0) },
                        onDelete: { library.remove(s.id) }
                    )
                }
                HStack(spacing: 6) {
                    Button {
                        library.add(BreakSuggestion(text: "新建议", symbol: "sparkles", applies: .any))
                    } label: {
                        Label("添加", systemImage: "plus")
                    }
                    Spacer()
                    Button("恢复默认设置") { library.resetToDefaults() }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                }
            }

            Section("提示音") {
                HStack {
                    Picker("", selection: $settings.soundName) {
                        ForEach(TimerSettings.availableSounds, id: \.self) { name in
                            Text(TimerSettings.soundLabel(name)).tag(name)
                        }
                    }
                    .labelsHidden()
                    Button {
                        if let s = NSSound(named: NSSound.Name(settings.soundName)) {
                            s.volume = Float(settings.volume)
                            s.play()
                        }
                    } label: {
                        Image(systemName: "play.circle.fill").accessibilityLabel("试听提示音")
                            .font(.system(size: 18))
                            .foregroundStyle(settings.accentColor)
                    }
                    .buttonStyle(.plain)
                }
                HStack(spacing: 8) {
                    Image(systemName: "speaker.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: $settings.volume, in: 0...1)
                    Text("\(Int(settings.volume * 100))%")
                        .monospacedDigit()
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }
            }

            Section("权限") {
                PermissionRow(permissions: permissions, accentColor: settings.accentColor)
            }

            Section("数据") {
                Button {
                    MarkdownExporter.exportFocusJournal(journal, projects: projects)
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("导出专注日志为 Markdown…")
                    }
                }
                Text("将完整的专注日志保存为本地 .md 文件。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                MiscFooter()
                    .listRowBackground(Color.clear)
            }
        }
        .onAppear { calendar.refreshAuthState() }
    }
}

private struct MiscFooter: View {
    private var versionString: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "版本 \(v)（\(b)）"
    }
    var body: some View {
        VStack(spacing: 4) {
            Text("Breaks \(versionString)")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("原作者 Gjin Prelvukaj")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }
}

// MARK: - Project Editor Row

struct ProjectCard: View {
    let project: FocusProject
    let onChange: (FocusProject) -> Void
    let onDelete: () -> Void
    let onDuplicate: () -> Void

    @State private var name: String
    @State private var color: Color
    @State private var archived: Bool
    @State private var hovering = false

    init(project: FocusProject,
         onChange: @escaping (FocusProject) -> Void,
         onDelete: @escaping () -> Void,
         onDuplicate: @escaping () -> Void) {
        self.project = project
        self.onChange = onChange
        self.onDelete = onDelete
        self.onDuplicate = onDuplicate
        _name = State(initialValue: project.name)
        _color = State(initialValue: project.color ?? .accentColor)
        _archived = State(initialValue: project.archived)
    }

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color)
                .frame(width: 4)
                .padding(.vertical, 6)

            HStack(spacing: 12) {
                ColorPicker("", selection: $color, supportsOpacity: false)
                    .labelsHidden()
                    .onChange(of: color) { _ in commit() }

                TextField("", text: $name, prompt: Text("未命名项目"))
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)
                    .onSubmit { commit() }

                Spacer(minLength: 8)

                if archived {
                    HStack(spacing: 4) {
                        Image(systemName: "archivebox.fill")
                            .font(.system(size: 10))
                        Text("已归档")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(.tertiary)
                }

                Menu {
                    Button {
                        archived.toggle()
                        commit()
                    } label: {
                        Label(archived ? "取消归档" : "归档",
                              systemImage: archived ? "tray.and.arrow.up" : "archivebox")
                    }
                    Button {
                        onDuplicate()
                    } label: {
                        Label("创建副本", systemImage: "doc.on.doc")
                    }
                    Divider()
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 20)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(hovering ? 0.07 : 0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
        .opacity(archived ? 0.6 : 1)
        .onHover { hovering = $0 }
        .contextMenu {
            Button("创建副本") { onDuplicate() }
            Button(archived ? "取消归档" : "归档") {
                archived.toggle()
                commit()
            }
            Divider()
            Button("删除", role: .destructive) { onDelete() }
        }
        .onChange(of: name) { _ in commit() }
    }

    private func commit() {
        var updated = project
        updated.name = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? project.name : name
        updated.colorHex = color.toHex()
        updated.archived = archived
        onChange(updated)
    }
}

// MARK: - Break Suggestion Editor Row

struct BreakSuggestionEditorRow: View {
    let suggestion: BreakSuggestion
    let accentColor: Color
    let onChange: (BreakSuggestion) -> Void
    let onDelete: () -> Void

    @State private var text: String
    @State private var symbol: String
    @State private var applies: BreakSuggestion.Applies

    init(suggestion: BreakSuggestion,
         accentColor: Color,
         onChange: @escaping (BreakSuggestion) -> Void,
         onDelete: @escaping () -> Void) {
        self.suggestion = suggestion
        self.accentColor = accentColor
        self.onChange = onChange
        self.onDelete = onDelete
        _text = State(initialValue: suggestion.text)
        _symbol = State(initialValue: suggestion.symbol)
        _applies = State(initialValue: suggestion.applies)
    }

    private static let symbolPalette: [(name: String, label: String)] = [
        ("eye", "护眼"),
        ("figure.flexibility", "拉伸"),
        ("figure.walk", "散步"),
        ("figure.cooldown", "放松"),
        ("figure.mind.and.body", "正念"),
        ("drop", "喝水"),
        ("leaf", "户外"),
        ("wind", "呼吸"),
        ("sun.max", "晒太阳"),
        ("cup.and.saucer", "喝茶"),
        ("hands.sparkles", "重置"),
        ("sparkles", "其他")
    ]

    var body: some View {
        HStack(spacing: 8) {
            Menu {
                ForEach(Self.symbolPalette, id: \.name) { entry in
                    Button {
                        symbol = entry.name
                    } label: {
                        Label(entry.label, systemImage: entry.name)
                    }
                }
            } label: {
                Image(systemName: symbol.isEmpty ? "sparkles" : symbol)
                    .foregroundStyle(accentColor)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("选择图标")

            TextField("休息建议", text: $text)
                .textFieldStyle(.plain)
                .onSubmit { commit() }

            Picker("", selection: $applies) {
                ForEach(BreakSuggestion.Applies.allCases) { a in
                    Text(a.label).tag(a)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 90)
            .onChange(of: applies) { _ in commit() }

            Button {
                onDelete()
            } label: {
                Image(systemName: "minus.circle").accessibilityLabel("删除建议")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .onChange(of: text) { _ in commit() }
        .onChange(of: symbol) { _ in commit() }
    }

    private func commit() {
        var updated = suggestion
        updated.text = text
        updated.symbol = symbol
        updated.applies = applies
        onChange(updated)
    }
}
