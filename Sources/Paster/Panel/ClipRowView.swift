import PasterCore
import SwiftUI

/// 행: 마지막 복사 시각 + 출처 앱 아이콘 + 제목 (+ ⚠, ⌘숫자 힌트).
struct ClipRowView: View {
    let item: ClipItem
    let isPinned: Bool
    let isSelected: Bool
    let isFocused: Bool
    let hasMissingFiles: Bool
    let hint: String?

    /// 행마다 만들지 않도록 하나만 쓴다. 고정 형식이라 POSIX 로케일, 시간대 변경은 따라간다
    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()

    var body: some View {
        HStack(spacing: 8) {
            // 고정폭 숫자라 행마다 폭이 같아 칼럼이 맞는다. 제목이 길어도 줄어들지 않는다
            Text(Self.timestampFormatter.string(from: item.lastCopiedAt))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .fixedSize()
            if let icon = AppIconCache.icon(for: item.sourceBundleID) {
                Image(nsImage: icon).resizable().frame(width: 16, height: 16)
            } else {
                Image(systemName: "doc.on.clipboard").frame(width: 16, height: 16)
            }
            if isPinned { Text("📌") }
            Text(item.title)
                .lineLimit(1)
                .truncationMode(.tail)
            if hasMissingFiles {
                Text("⚠").help("원본 파일이 없습니다")
            }
            Spacer(minLength: 4)
            if let hint {
                Text(hint).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(selectionBackground)
    }

    @ViewBuilder
    private var selectionBackground: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: 5)
                .fill(isFocused ? Color.accentColor.opacity(0.35) : Color.secondary.opacity(0.15))
                .padding(.horizontal, 4)
        }
    }
}
