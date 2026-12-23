//
//  TimerContentView.swift
//  Breaks
//
//  Main timer page: dashboard, reflection panel, idle prompt, controls.
//

import SwiftUI
import AppKit

// MARK: - Timer View

struct TimerContent: View {
    @ObservedObject var timer: BreakTimer
    @ObservedObject var journal: FocusJournal
    @ObservedObject var settings: TimerSettings
    @ObservedObject var projects: FocusProjectLibrary
    @Binding var showingStats: Bool
    @State private var showResetConfirm = false

    var body: some View {
        VStack(spacing: 12) {
            toolbar

            if journal.needsCheckIn {
                MorningCheckIn(journal: journal, accentColor: settings.accentColor)
            } else {
                TodayDashboard(
                    journal: journal,
                    projects: projects,
                    completed: timer.history.totalToday(),
                    accentColor: settings.accentColor,
                    openProjectSettings: { SettingsWindowOpener.open() },
                    resetToday: { timer.resetToday() }
                )
            }

            if journal.pendingBlock != nil {
                ReflectionPanel(timer: timer, settings: settings, accentColor: settings.accentColor)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            if timer.idlePrompt != nil {
                IdlePromptPanel(timer: timer, settings: settings, accentColor: settings.accentColor)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            if timer.history.totalToday() >= journal.dailyGoal {
                DailyRecap(journal: journal, settings: settings, completed: timer.history.totalToday(), accentColor: settings.accentColor)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }

            TimerRing(timer: timer, clock: timer.clock, accentColor: settings.accentColor)
                .padding(.vertical, 2)

            ModeSegmentedPicker(
                selectedMode: timer.mode,
                durations: BreakTimer.Mode.allCases.map { ($0, settings.minutes(for: $0)) },
                accentColor: settings.accentColor
            ) { mode in
                withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                    timer.setMode(mode)
                }
            }

            if timer.mode != .work {
                BreakSuggestionView(mode: timer.mode, library: timer.suggestions)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            controls

            Rectangle()
                .fill(Color.secondary.opacity(0.18))
                .frame(height: 0.5)
                .padding(.top, 2)

            if showResetConfirm {
                HStack(spacing: 8) {
                    Text("要重置今天的专注记录、重点和循环吗？")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button("取消") {
                        withAnimation(.breaksQuick) {
                            showResetConfirm = false
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    Button("重置") {
                        timer.resetToday()
                        withAnimation(.breaksQuick) {
                            showResetConfirm = false
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .tint(.red)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                HStack(spacing: 12) {
                    FooterLink(title: "重置今天", systemImage: "arrow.counterclockwise") {
                        withAnimation(.breaksQuick) {
                            showResetConfirm = true
                        }
                    }
                    Spacer()
                    FooterLink(title: "退出", systemImage: "power") {
                        NSApp.terminate(nil)
                    }
                    .keyboardShortcut("q")
                }
                .transition(.opacity)
            }
        }
        .padding(14)
        .tint(settings.accentColor)
        .animation(.breaksDefault, value: timer.idlePrompt?.id)
        .animation(.breaksDefault, value: journal.pendingBlock?.id)
        .animation(.breaksDefault, value: timer.history.totalToday() >= journal.dailyGoal)
        .animation(.easeInOut(duration: 0.25), value: timer.mode)
    }

    private var toolbar: some View {
        HStack {
            Button { showingStats = true } label: {
                Image(systemName: "chart.bar")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 13, weight: .medium))
            }
            .buttonStyle(ToolbarIconStyle())
            .help("统计")
            Spacer()
            settingsButton
                .buttonStyle(ToolbarIconStyle())
                .help("设置")
                .keyboardShortcut(",", modifiers: [.command])
        }
    }

    @ViewBuilder
    private var settingsButton: some View {
        let icon = Image(systemName: "gearshape")
            .foregroundStyle(.secondary)
            .font(.system(size: 13, weight: .medium))
        if #available(macOS 14.0, *) {
            SettingsLink { icon }
        } else {
            Button { SettingsWindowOpener.open() } label: { icon }
        }
    }

    private var controls: some View {
        HStack(spacing: 8) {
            Group {
                if timer.isRunning {
                    Button { timer.pause() } label: {
                        Label("暂停", systemImage: "pause.fill")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .keyboardShortcut(.space, modifiers: [])
                } else {
                    Button { timer.start() } label: {
                        Label(startButtonTitle, systemImage: "play.fill")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled(timer.remaining == 0)
                }
            }
            .buttonStyle(HapticPrimaryButtonStyle(tint: settings.accentColor))
            .animation(.spring(response: 0.32, dampingFraction: 0.78), value: timer.isRunning)

            Button { timer.reset() } label: {
                Image(systemName: "arrow.counterclockwise")
            }
            .keyboardShortcut("r", modifiers: [])
            .help("重置")
            .controlSize(.large)
            .buttonStyle(.bordered)

            Button { timer.skip() } label: {
                Image(systemName: "forward.end.fill")
            }
            .help("跳过当前阶段")
            .controlSize(.large)
            .buttonStyle(.bordered)
        }
        .tint(settings.accentColor)
    }

    private var startButtonTitle: String {
        if timer.remaining < timer.duration { return "继续计时" }
        if timer.mode != .work { return "开始" + timer.mode.shortLabel }
        if journal.needsCheckIn { return "开始今天的专注" }
        if timer.history.totalToday() == 0 { return "开始第一个番茄" }
        return "开始下一个番茄"
    }
}

// MARK: - Morning Check-In

struct MorningCheckIn: View {
    @ObservedObject var journal: FocusJournal
    let accentColor: Color
    @State private var focusText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("今天")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            TextField("今天想专注做什么？", text: $focusText)
                .textFieldStyle(.roundedBorder)
                .onSubmit { startDay() }
            HStack(spacing: 8) {
                Button {
                    startDay()
                } label: {
                    Label("设为今日重点", systemImage: "sun.max.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(focusText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if journal.previousFocus != nil {
                    Button("继续") {
                        journal.continuePreviousFocus()
                    }
                    .buttonStyle(.bordered)
                    .help("继续昨天的任务")
                }
            }
            .tint(accentColor)
            if let previousFocus = journal.previousFocus {
                Text("继续昨天的任务「\(previousFocus)」")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .onAppear {
            if focusText.isEmpty {
                focusText = journal.previousFocus ?? ""
            }
        }
    }

    private func startDay() {
        journal.startDay(with: focusText)
    }
}

// MARK: - Today Dashboard

struct TodayDashboard: View {
    @ObservedObject var journal: FocusJournal
    @ObservedObject var projects: FocusProjectLibrary
    let completed: Int
    let accentColor: Color
    let openProjectSettings: () -> Void
    let resetToday: () -> Void
    @State private var expanded = false
    @State private var focusDraft = ""
    @State private var editingToday = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            progressBar
            if expanded {
                expandedControls
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.breaksDefault, value: expanded)
        .animation(.breaksDefault, value: editingToday)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("今天")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Text(journal.primaryFocus.isEmpty ? "未命名" : journal.primaryFocus)
                    .font(.headline)
                    .lineLimit(1)
                    .foregroundStyle(journal.primaryFocus.isEmpty ? .secondary : .primary)
            }
            Spacer()
            Text("\(min(completed, journal.dailyGoal))/\(journal.dailyGoal)")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(completed >= journal.dailyGoal ? accentColor : .primary)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.4, dampingFraction: 0.75), value: completed)
            Button {
                expanded.toggle()
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .background(
                        Circle()
                            .fill(Color.secondary.opacity(expanded ? 0.18 : 0.08))
                    )
            }
            .buttonStyle(.plain)
            .help("更多")
        }
    }

    private var progressBar: some View {
        HStack(spacing: 5) {
            ForEach(0..<journal.dailyGoal, id: \.self) { index in
                Capsule()
                    .fill(index < completed ? accentColor : Color.secondary.opacity(0.18))
                    .frame(height: 6)
                    .animation(.spring(response: 0.4, dampingFraction: 0.75).delay(Double(index) * 0.03),
                               value: completed)
            }
        }
    }

    @ViewBuilder
    private var expandedControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            if editingToday {
                HStack(spacing: 6) {
                    TextField("今日重点", text: $focusDraft)
                        .textFieldStyle(.roundedBorder)
                    Button("保存") {
                        journal.setPrimaryFocus(focusDraft)
                        editingToday = false
                    }
                    .buttonStyle(.borderedProminent)
                    Button {
                        editingToday = false
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .buttonStyle(.bordered)
                    .help("取消")
                }
                .controlSize(.small)
                .tint(accentColor)
            }

            HStack {
                Text("每日目标")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(journal.dailyGoal) 个番茄")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Stepper("", value: $journal.dailyGoal, in: 1...12)
                    .labelsHidden()
            }
            .font(.caption)

            TextField("这次专注要做什么？", text: $journal.currentBlockLabel)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)

            HStack(spacing: 6) {
                Text("项目")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Menu {
                    Button {
                        journal.currentProjectID = nil
                    } label: {
                        if journal.currentProjectID == nil {
                            Label("未分配项目", systemImage: "checkmark")
                        } else {
                            Text("未分配项目")
                        }
                    }
                    if !projects.activeProjects.isEmpty {
                        Divider()
                        ForEach(projects.activeProjects) { project in
                            Button {
                                journal.currentProjectID = project.id
                            } label: {
                                if journal.currentProjectID == project.id {
                                    Label(project.name, systemImage: "checkmark")
                                } else {
                                    Text(project.name)
                                }
                            }
                        }
                    }
                    Divider()
                    if #available(macOS 14.0, *) {
                        SettingsLink {
                            Text("管理项目…")
                        }
                    } else {
                        Button("管理项目…") {
                            openProjectSettings()
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        if let project = projects.project(for: journal.currentProjectID) {
                            if let color = project.color {
                                Circle().fill(color).frame(width: 8, height: 8)
                            }
                            Text(project.name)
                        } else {
                            Text("未分配项目")
                                .foregroundStyle(.secondary)
                        }
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }

            HStack {
                Button {
                    focusDraft = journal.primaryFocus
                    editingToday = true
                } label: {
                    Label("编辑今日重点", systemImage: "pencil")
                }
                Spacer()
                Button(role: .destructive) {
                    resetToday()
                } label: {
                    Label("重置今天", systemImage: "arrow.counterclockwise")
                }
            }
            .buttonStyle(.plain)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.top, 2)
    }
}

// MARK: - Reflection Panel

struct ReflectionPanel: View {
    @ObservedObject var timer: BreakTimer
    @ObservedObject var settings: TimerSettings
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("这次专注得怎么样？")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            HStack(spacing: 6) {
                outcomeButton(.good)
                outcomeButton(.messy)
                Button {
                    timer.resolvePendingBlock(as: .skipped)
                } label: {
                    Label("跳过", systemImage: FocusOutcome.skipped.systemImage)
                        .labelStyle(.titleAndIcon)
                        .frame(maxWidth: .infinity)
                }
                .help("跳过本次评价")
            }
            .buttonStyle(.bordered)
            .tint(accentColor)
        }
        .padding(10)
        .glassCard(tint: accentColor)
    }

    private func outcomeButton(_ outcome: FocusOutcome) -> some View {
        Button {
            timer.resolvePendingBlock(as: outcome)
        } label: {
            Label(outcome.displayName, systemImage: outcome.systemImage)
                .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Idle Prompt Panel

struct IdlePromptPanel: View {
    @ObservedObject var timer: BreakTimer
    @ObservedObject var settings: TimerSettings
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "moon.zzz.fill")
                    .foregroundStyle(accentColor)
                Text("离开期间已暂停")
                    .font(.caption.weight(.semibold))
                Spacer()
                if let idlePrompt = timer.idlePrompt {
                    Text("已离开 \(Int(idlePrompt.idleSeconds / 60)) 分钟")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            Text("已补回离开的时间，准备好后即可继续。")
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                Button {
                    timer.resumeAfterIdle()
                } label: {
                    Label("继续", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                Button {
                    timer.resetAfterIdle()
                } label: {
                    Label("重置", systemImage: "arrow.counterclockwise")
                        .labelStyle(.iconOnly)
                        .frame(width: 38)
                }
                .help("重置本次计时")
            }
            .buttonStyle(.bordered)
            .tint(accentColor)
        }
        .padding(10)
        .glassCard()
    }
}

// MARK: - Daily Recap

struct DailyRecap: View {
    @ObservedObject var journal: FocusJournal
    @ObservedObject var settings: TimerSettings
    let completed: Int
    let accentColor: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text("已达成今日目标")
                    .font(.caption.weight(.semibold))
                Text("完成 \(completed) 个番茄，专注 \(journal.focusedMinutesToday()) 分钟")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(9)
        .glassCard()
    }
}
