//
//  DiffView.swift
//  OpenCodeMobile
//
//  统一差异渲染：工具卡片里的片段与会话级 Diff 面板共用。
//

import SwiftUI

struct DiffBlockView: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let patch: String

    private var lines: [DiffLine] { UnifiedDiff.parse(patch) }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(lines) { line in
                    row(line)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .background(palette.panel)
    }

    private func row(_ line: DiffLine) -> some View {
        HStack(alignment: .top, spacing: 0) {
            if line.kind == .hunk {
                Text(line.text)
                    .font(theme.mono(10.5))
                    .foregroundColor(palette.diffContext)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
            } else {
                gutter(line.oldNumber)
                gutter(line.newNumber)
                Text(sign(line.kind))
                    .font(theme.mono(11.5))
                    .foregroundColor(textColor(line.kind))
                    .frame(width: 14, alignment: .center)
                Text(line.text.isEmpty ? " " : line.text)
                    .font(theme.mono(11.5))
                    .foregroundColor(textColor(line.kind))
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.trailing, 12)
                    .padding(.vertical, 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background(line.kind))
    }

    private func gutter(_ number: Int?) -> some View {
        Text(number.map(String.init) ?? "")
            .font(theme.mono(9.5))
            .foregroundColor(palette.faint)
            .frame(width: 28, alignment: .trailing)
            .padding(.trailing, 6)
            .padding(.vertical, 1)
    }

    private func sign(_ kind: DiffLine.Kind) -> String {
        switch kind {
        case .added: return "+"
        case .removed: return "-"
        default: return " "
        }
    }

    private func textColor(_ kind: DiffLine.Kind) -> Color {
        switch kind {
        case .added: return palette.diffAdded
        case .removed: return palette.diffRemoved
        case .hunk: return palette.diffContext
        case .context: return palette.text.opacity(0.85)
        }
    }

    private func background(_ kind: DiffLine.Kind) -> Color {
        switch kind {
        case .added: return palette.diffAddedBg
        case .removed: return palette.diffRemovedBg
        case .hunk: return palette.element.opacity(0.7)
        case .context: return .clear
        }
    }
}

// MARK: - 会话 Diff 面板

struct SessionDiffSheet: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.presentationMode) private var presentationMode

    @State private var files: [FileDiff] = []
    @State private var isLoading = true
    @State private var error: String?
    @State private var collapsed: Set<String> = []

    let loader: () async throws -> [FileDiff]

    var body: some View {
        NavigationView {
            ZStack {
                palette.background.ignoresSafeArea()

                if isLoading {
                    LoadingRow(text: "读取差异")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error {
                    EmptyStateView(icon: "exclamationmark.triangle", title: "无法读取差异", message: error)
                } else if files.isEmpty {
                    EmptyStateView(icon: "checkmark.seal", title: "没有文件变更", message: "这个会话还没有产生工作区改动。")
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(files) { file in
                                fileCard(file)
                            }
                        }
                        .padding(14)
                    }
                }
            }
            .navigationTitle("变更")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { presentationMode.wrappedValue.dismiss() }
                        .font(theme.ui(14, .semibold))
                        .foregroundColor(palette.accent)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .task {
            do {
                files = try await loader()
            } catch {
                self.error = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func fileCard(_ file: FileDiff) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    if collapsed.contains(file.id) { collapsed.remove(file.id) } else { collapsed.insert(file.id) }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "doc.text")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(palette.muted)
                    Text(file.file)
                        .font(theme.mono(11.5))
                        .foregroundColor(palette.text)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 8)
                    Text("+\(file.additions)")
                        .font(theme.mono(10.5, .medium))
                        .foregroundColor(palette.diffAdded)
                    Text("-\(file.deletions)")
                        .font(theme.mono(10.5, .medium))
                        .foregroundColor(palette.diffRemoved)
                    Image(systemName: collapsed.contains(file.id) ? "chevron.down" : "chevron.up")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(palette.faint)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.995))

            if !collapsed.contains(file.id) {
                Hairline()
                if file.isBinary {
                    Text("二进制文件")
                        .font(theme.mono(11))
                        .foregroundColor(palette.muted)
                        .padding(12)
                } else {
                    DiffBlockView(patch: file.patch)
                }
            }
        }
        .card(radius: Metrics.radius, fill: palette.panel)
        .clipped()
    }
}
