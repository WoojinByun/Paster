import PasterCore
import SwiftUI

/// Clipboard 또는 Pinned 칼럼.
struct ClipColumnView: View {
    let model: PanelModel
    let column: PanelColumn
    let title: String
    /// 목록 스크롤 영역의 보이는 높이 · 가장 큰 행 높이. PageUp / PageDown 의 pageSize 를 여기서 계산한다
    @State private var visibleHeight: CGFloat = 0
    @State private var rowHeight: CGFloat = 0

    private var items: [ClipItem] { model.items(in: column) }
    private var selectedIndex: Int { model.state.selectedIndex(in: column) }
    /// ⌘숫자 힌트 대상 (검색창 포커스면 Clipboard)
    private var isActive: Bool { model.state.activeColumn == column }
    /// 실제 키보드 포커스. 강조 색은 이때만 쓴다
    private var hasFocus: Bool { model.state.focus == (column == .clipboard ? .clipboard : .pinned) }
    private var pageSize: Int { PanelState.pageSize(visibleHeight: visibleHeight, rowHeight: rowHeight) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(headerTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            if items.isEmpty {
                emptyHint
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// 필터가 켜져 있으면 "Clipboard · 이미지" 처럼 붙인다
    private var headerTitle: String {
        guard let label = model.state.filter.label else { return title }
        return "\(title) · \(label)"
    }

    private var emptyText: String {
        let state = model.state
        if !state.query.isEmpty { return "검색 결과가 없습니다" }
        if let label = state.filter.label {
            return column == .pinned ? "고정한 \(label) 항목이 없습니다" : "\(label) 항목이 없습니다"
        }
        return column == .pinned
            ? "\(model.shortcuts[.togglePin].displayName)로 고정"
            : "복사한 항목이 여기에 표시됩니다"
    }

    @ViewBuilder
    private var emptyHint: some View {
        Text(emptyText)
            .font(.callout)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        ClipRowView(
                            item: item,
                            isPinned: column == .pinned,
                            isSelected: index == selectedIndex,
                            isFocused: hasFocus,
                            hasMissingFiles: item.id.map(model.hasMissingFiles) ?? false,
                            hint: isActive && index < 9 ? "⌘\(index + 1)" : nil
                        )
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { height in
                            if height > rowHeight { rowHeight = height }
                        }
                        .id(item.id)
                        .contentShape(Rectangle())
                        // 마우스를 실제로 움직였을 때만 선택한다. 키보드 스크롤 · 새 항목으로 행이 포인터 밑을 지나갈 때는 그대로 둔다
                        .overlay(MouseTracker(onMove: { model.send(.hover(column, index)) }))
                        // 더블클릭 인식을 기다리지 않도록 단일 탭만 둔다. 클릭한 행을 선택하고 바로 붙여넣는다
                        .onTapGesture { model.send(.click(column, index)) }
                    }
                }
            }
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { visibleHeight = $0 }
            // anchor 없이 최소한만 스크롤해 선택을 보이게 한다. LazyVStack 이 아직 만들지 않은 행도 id 로 찾아가므로
            // PageDown · End 처럼 멀리 뛰어도 따라간다
            .onChange(of: selectedIndex) { _, newValue in
                // 마우스로 고른 행은 이미 보이므로 스크롤하지 않는다 (가장자리 행에서 목록이 움직이지 않게)
                guard model.scrollsToSelection else { return }
                if items.indices.contains(newValue) { proxy.scrollTo(items[newValue].id) }
            }
            .onChange(of: pageSize, initial: true) { _, newValue in
                model.setPageSize(newValue, for: column)
            }
        }
    }
}
