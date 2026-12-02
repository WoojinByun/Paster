import AppKit
import KeyboardShortcuts
import PasterCore

extension PanelShortcut {
    /// ⌃⌥⇧⌘ + 키 이름. 글자 키는 현재 자판 배열(한글 입력 중이면 그 밑의 영문 배열)의 글자를 쓰고,
    /// 얻지 못하면 US 배열 기준 이름으로 대신한다.
    @MainActor
    var displayName: String {
        guard PanelShortcut.specialKeyName(for: keyCode) == nil else { return displayString() }
        // 전역 단축키로 등록하지 않고 키 이름을 얻는 데만 쓴다
        let name = KeyboardShortcuts.Shortcut(carbonKeyCode: Int(keyCode)).description
        guard !name.isEmpty, !name.contains("\u{FFFD}") else { return displayString() }
        return displayString(keyName: name)
    }

    init(_ shortcut: KeyboardShortcuts.Shortcut) {
        self.init(keyCode: UInt16(truncatingIfNeeded: shortcut.carbonKeyCode), modifiers: KeyModifiers(shortcut.modifiers))
    }
}
