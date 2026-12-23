import Foundation
import AppKit
import UniformTypeIdentifiers

enum MarkdownExporter {
    @MainActor
    static func exportFocusJournal(_ journal: FocusJournal, projects: FocusProjectLibrary) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "md") ?? .plainText]
        panel.nameFieldStringValue = defaultFilename()
        panel.title = "导出专注日志"
        panel.message = "选择保存 Markdown 专注日志的位置。"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let markdown = render(journal: journal, projects: projects)
        do {
            try markdown.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            let alert = NSAlert()
            alert.messageText = "无法保存专注日志"
            alert.informativeText = "请检查保存位置、写入权限和磁盘空间。（错误代码 \((error as NSError).code)）"
            alert.alertStyle = .warning
            alert.runModal()
        }
    }

    private static func defaultFilename() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd"
        return "Breaks-专注日志-\(formatter.string(from: Date())).md"
    }

    @MainActor
    private static func render(journal: FocusJournal, projects: FocusProjectLibrary) -> String {
        let calendar = Calendar.current
        let logs = journal.blockLogs.sorted { $0.date > $1.date }
        let exportDateFormatter = DateFormatter()
        exportDateFormatter.locale = Locale(identifier: "zh_CN")
        exportDateFormatter.dateStyle = .full
        exportDateFormatter.timeStyle = .short

        var out: [String] = []
        out.append("# Breaks 专注日志")
        out.append("")
        out.append("_导出时间 \(exportDateFormatter.string(from: Date()))_")
        out.append("")

        if let focus = journal.priorities.first(where: { !$0.isEmpty }) {
            out.append("**今日重点**　\(focus)")
            out.append("")
        }

        if logs.isEmpty {
            out.append("_暂无专注记录。_")
            return out.joined(separator: "\n")
        }

        var byDay: [Date: [FocusBlockLog]] = [:]
        for log in logs {
            let day = calendar.startOfDay(for: log.date)
            byDay[day, default: []].append(log)
        }

        let dayHeader = DateFormatter()
        dayHeader.locale = Locale(identifier: "zh_CN")
        dayHeader.dateFormat = "yyyy年M月d日 EEEE"

        let timeFmt = DateFormatter()
        timeFmt.locale = Locale(identifier: "zh_CN")
        timeFmt.dateFormat = "HH:mm"

        for day in byDay.keys.sorted(by: >) {
            let dayLogs = byDay[day] ?? []
            let total = dayLogs.filter { $0.outcome != .skipped }.reduce(0) { $0 + $1.minutes }
            out.append("## \(dayHeader.string(from: day))")
            out.append("")
            out.append("共 \(dayLogs.count) 次 · 专注 \(total) 分钟")
            out.append("")
            for log in dayLogs.sorted(by: { $0.date < $1.date }) {
                let icon: String
                switch log.outcome {
                case .good: icon = "✓"
                case .messy: icon = "≈"
                case .skipped: icon = "✗"
                }
                let project = log.projectName.flatMap { $0.isEmpty ? nil : " · \($0)" } ?? ""
                out.append("- \(icon) **\(timeFmt.string(from: log.date))** — \(log.label)（\(log.minutes) 分钟\(project)）")
            }
            out.append("")
        }

        let activeProjects = projects.activeProjects
        if !activeProjects.isEmpty {
            out.append("## 项目")
            out.append("")
            for p in activeProjects {
                out.append("- \(p.name)")
            }
        }

        return out.joined(separator: "\n")
    }
}
