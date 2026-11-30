//
//  Pickers.swift
//  OpenCodeMobile
//
//  模型 / Agent 选择面板。列表按 provider 分组，保持终端式的密度。
//

import SwiftUI

struct ModelPickerView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette
    @Environment(\.presentationMode) private var presentationMode

    let models: [ModelInfo]
    let current: ModelRef?
    var onSelect: (ModelRef) -> Void

    @State private var search = ""

    private struct ModelGroup: Identifiable {
        let id: String
        let models: [ModelInfo]
    }

    private var grouped: [ModelGroup] {
        let filtered = search.isEmpty
            ? models
            : models.filter {
                $0.name.localizedCaseInsensitiveContains(search)
                    || $0.modelID.localizedCaseInsensitiveContains(search)
                    || $0.providerID.localizedCaseInsensitiveContains(search)
            }
        let dictionary = Dictionary(grouping: filtered, by: \.providerID)
        return dictionary.keys.sorted().map { key in
            ModelGroup(id: key, models: dictionary[key]?.sorted { $0.name < $1.name } ?? [])
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                searchField
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(grouped) { group in
                            HStack(spacing: 8) {
                                Eyebrow(text: group.id, size: 9)
                                Hairline()
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 14)
                            .padding(.bottom, 4)

                            ForEach(group.models) { model in
                                row(model)
                            }
                        }
                        if grouped.isEmpty {
                            EmptyStateView(icon: "cpu", title: "没有可用模型", message: "检查服务端的 provider 凭据是否配置完成。")
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("选择模型")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { presentationMode.wrappedValue.dismiss() }
                        .font(theme.ui(14, .semibold))
                        .foregroundColor(palette.accent)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11))
                .foregroundColor(palette.faint)
            TextField("搜索模型", text: $search)
                .font(theme.ui(13))
                .foregroundColor(palette.text)
                .autocapitalization(.none)
                .disableAutocorrection(true)
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .card(radius: Metrics.radius, fill: palette.panel)
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private func row(_ model: ModelInfo) -> some View {
        let selected = model.modelID == current?.id && model.providerID == current?.providerID
        return Button {
            onSelect(model.ref)
            theme.impact()
            presentationMode.wrappedValue.dismiss()
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.name)
                        .font(theme.ui(13.5, selected ? .semibold : .regular))
                        .foregroundColor(palette.text)
                    Text(model.modelID)
                        .font(theme.mono(9.5))
                        .foregroundColor(palette.faint)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer(minLength: 6)
                if let limit = model.limit {
                    Text("\(limit.context / 1000)k")
                        .font(theme.mono(9))
                        .foregroundColor(palette.faint)
                }
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(palette.accent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.995))
    }
}

// MARK: - Agent

struct AgentPickerView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette
    @Environment(\.presentationMode) private var presentationMode

    let agents: [AgentInfo]
    let current: String?
    var onSelect: (String) -> Void

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(agents) { agent in
                        Button {
                            onSelect(agent.id)
                            theme.impact()
                            presentationMode.wrappedValue.dismiss()
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(palette.element)
                                    Image(systemName: agentIcon(agent.id))
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(palette.muted)
                                }
                                .frame(width: 28, height: 28)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(agent.name)
                                        .font(theme.ui(13.5, agent.id == current ? .semibold : .regular))
                                        .foregroundColor(palette.text)
                                    if let description = agent.description, !description.isEmpty {
                                        Text(description)
                                            .font(theme.ui(11.5))
                                            .foregroundColor(palette.faint)
                                            .lineLimit(2)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    Text(agent.id)
                                        .font(theme.mono(9))
                                        .foregroundColor(palette.faint.opacity(0.8))
                                }
                                Spacer(minLength: 4)
                                if agent.id == current {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(palette.accent)
                                        .padding(.top, 6)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.995))

                        Hairline(inset: 16)
                    }
                }
                .padding(.top, 6)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("选择 Agent")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { presentationMode.wrappedValue.dismiss() }
                        .font(theme.ui(14, .semibold))
                        .foregroundColor(palette.accent)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func agentIcon(_ id: String) -> String {
        let lower = id.lowercased()
        if lower.contains("plan") { return "map" }
        if lower.contains("build") { return "hammer" }
        if lower.contains("review") { return "checkmark.seal" }
        if lower.contains("explore") || lower.contains("search") { return "magnifyingglass" }
        if lower.contains("doc") { return "doc.text" }
        return "person.crop.square"
    }
}
