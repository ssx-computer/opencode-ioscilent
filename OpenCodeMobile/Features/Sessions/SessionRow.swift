//
//  SessionRow.swift
//  OpenCodeMobile
//

import SwiftUI

struct SessionRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let session: Session
    var running: Bool
    var showSeparator: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        if running {
                            StatusDot(color: palette.accent, pulsing: true, size: 5)
                        }
                        Text(session.displayTitle)
                            .font(theme.ui(14.5, .medium))
                            .foregroundColor(palette.text)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        if session.isSubagent {
                            Image(systemName: "arrow.triangle.branch")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(palette.reasoning.opacity(0.8))
                        }
                        if session.isArchived {
                            Text("归档")
                                .font(theme.mono(8.5, .medium))
                                .foregroundColor(palette.faint)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .strokeBorder(palette.border, lineWidth: Metrics.hairline)
                                )
                        }
                    }

                    HStack(spacing: 5) {
                        if let directory = session.directoryName {
                            Text(directory)
                                .font(theme.mono(9.5))
                                .foregroundColor(palette.muted)
                                .lineLimit(1)
                            Text("·")
                                .font(theme.mono(9.5))
                                .foregroundColor(palette.faint)
                        }
                        Text(RelativeTime.short(session.updatedDate))
                            .font(theme.mono(9.5))
                            .foregroundColor(palette.faint)
                        if !session.costText.isEmpty {
                            Text("·")
                                .font(theme.mono(9.5))
                                .foregroundColor(palette.faint)
                            Text(session.costText)
                                .font(theme.mono(9.5))
                                .foregroundColor(palette.muted)
                        }
                        if running {
                            Text("·")
                                .font(theme.mono(9.5))
                                .foregroundColor(palette.faint)
                            Text("运行中")
                                .font(theme.mono(9.5, .medium))
                                .foregroundColor(palette.accent)
                        }
                    }
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(palette.faint.opacity(0.7))
                    .padding(.top, 5)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 11)

            if showSeparator {
                Hairline(inset: 15)
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - 时间

enum RelativeTime {
    static func short(_ date: Date, now: Date = Date()) -> String {
        let seconds = now.timeIntervalSince(date)
        if seconds < 60 { return "刚刚" }
        if seconds < 3600 { return "\(Int(seconds / 60)) 分钟前" }
        if seconds < 86_400 { return "\(Int(seconds / 3600)) 小时前" }

        let calendar = Calendar.current
        if calendar.isDateInYesterday(date) { return "昨天" }
        let days = Int(seconds / 86_400)
        if days < 7 { return "\(days) 天前" }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = calendar.isDate(date, equalTo: now, toGranularity: .year) ? "M月d日" : "yyyy年M月"
        return formatter.string(from: date)
    }

    static func clock(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - 分组

struct SessionGroup: Identifiable {
    let id: String
    let title: String
    let sessions: [Session]
}

enum SessionGrouping {
    static func groups(_ sessions: [Session]) -> [SessionGroup] {
        let calendar = Calendar.current
        var today: [Session] = []
        var yesterday: [Session] = []
        var week: [Session] = []
        var older: [Session] = []

        for session in sessions {
            let date = session.updatedDate
            if calendar.isDateInToday(date) {
                today.append(session)
            } else if calendar.isDateInYesterday(date) {
                yesterday.append(session)
            } else if let days = calendar.dateComponents([.day], from: date, to: Date()).day, days < 7 {
                week.append(session)
            } else {
                older.append(session)
            }
        }

        var result: [SessionGroup] = []
        if !today.isEmpty { result.append(SessionGroup(id: "today", title: "今天", sessions: today)) }
        if !yesterday.isEmpty { result.append(SessionGroup(id: "yesterday", title: "昨天", sessions: yesterday)) }
        if !week.isEmpty { result.append(SessionGroup(id: "week", title: "最近七天", sessions: week)) }
        if !older.isEmpty { result.append(SessionGroup(id: "older", title: "更早", sessions: older)) }
        return result
    }
}
