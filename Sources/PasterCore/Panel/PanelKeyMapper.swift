/// 수정 키. 앱은 NSEvent.ModifierFlags 에서 이 네 개만 옮겨 담는다.
public struct KeyModifiers: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let command = KeyModifiers(rawValue: 1 << 0)
    public static let option = KeyModifiers(rawValue: 1 << 1)
    public static let shift = KeyModifiers(rawValue: 1 << 2)
    public static let control = KeyModifiers(rawValue: 1 << 3)
}

/// keyDown (가상 키 코드 + 수정 키 + 글자) → PanelKey. nil 이면 패널이 관여하지 않는 키다.
public enum PanelKeyMapper {
    /// Carbon kVK_* 값
    public enum KeyCode {
        public static let returnKey: UInt16 = 36
        public static let keypadEnter: UInt16 = 76
        public static let tab: UInt16 = 48
        public static let delete: UInt16 = 51
        public static let escape: UInt16 = 53
        public static let leftArrow: UInt16 = 123
        public static let rightArrow: UInt16 = 124
        public static let downArrow: UInt16 = 125
        public static let upArrow: UInt16 = 126
        /// kVK_Home · kVK_End · kVK_PageUp · kVK_PageDown (맥 키보드에서는 fn+← / → / ↑ / ↓)
        public static let home: UInt16 = 115
        public static let end: UInt16 = 119
        public static let pageUp: UInt16 = 116
        public static let pageDown: UInt16 = 121
        /// kVK_ANSI_Comma
        public static let comma: UInt16 = 43
        /// 숫자 줄 1~9 (자판 배열과 무관한 물리 키)
        public static let digits: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]
    }

    /// - Parameters:
    ///   - characters: `charactersIgnoringModifiers` (⌘, · 단축키 판별용)
    ///   - shortcuts: 설정의 패널 단축키 (고정/해제 · 종류 필터)
    public static func key(
        keyCode: UInt16,
        modifiers: KeyModifiers,
        characters: String?,
        shortcuts: PanelShortcuts = .default
    ) -> PanelKey? {
        // 고정 키가 먼저다. 설정이 막지만, 저장된 값이 고정 키와 겹쳐도 패널 기본 동작이 깨지지 않게 한다
        if let fixed = fixedKey(keyCode: keyCode, modifiers: modifiers, characters: characters), fixed != .textInput {
            return fixed
        }
        // ⌃A · ⌃F · ⌃T 등은 검색창의 Emacs 편집 키라, 단축키로 지정돼 있으면 검색창보다 먼저 가로챈다
        if let action = shortcuts.action(keyCode: keyCode, modifiers: modifiers, characters: characters) {
            return action.panelKey
        }
        return fixedKey(keyCode: keyCode, modifiers: modifiers, characters: characters)
    }

    /// 설정과 무관한 패널 고정 키. 단축키 검증도 이것으로 고정 키를 가린다.
    static func fixedKey(keyCode: UInt16, modifiers: KeyModifiers, characters: String?) -> PanelKey? {
        switch keyCode {
        case KeyCode.returnKey, KeyCode.keypadEnter:
            switch modifiers {
            case []: return .enter
            case .shift: return .shiftEnter
            case .command: return .cmdEnter
            default: return nil
            }
        case KeyCode.escape:
            return modifiers.isEmpty ? .escape : nil
        case KeyCode.upArrow:
            if modifiers == [.command, .option] { return .optCmdUp }
            return modifiers.isEmpty ? .up : nil
        case KeyCode.downArrow:
            if modifiers == [.command, .option] { return .optCmdDown }
            return modifiers.isEmpty ? .down : nil
        case KeyCode.leftArrow:
            return modifiers.isEmpty ? .left : nil
        case KeyCode.rightArrow:
            return modifiers.isEmpty ? .right : nil
        case KeyCode.delete:
            if modifiers == .command { return .cmdDelete }
            return modifiers.isDisjoint(with: [.command, .control]) ? .textInput : nil
        // 글자가 기능 키 영역(U+F7xx)이라 키 코드로만 판별한다. 수정 키가 있으면 예전처럼 흘려보낸다
        case KeyCode.pageUp:
            return modifiers.isEmpty ? .pageUp : nil
        case KeyCode.pageDown:
            return modifiers.isEmpty ? .pageDown : nil
        case KeyCode.home:
            return modifiers.isEmpty ? .home : nil
        case KeyCode.end:
            return modifiers.isEmpty ? .end : nil
        case KeyCode.tab:
            return nil
        default:
            break
        }

        if modifiers == .command {
            if let digit = KeyCode.digits.firstIndex(of: keyCode) { return .cmdNumber(digit + 1) }
            if isComma(keyCode: keyCode, characters: characters) { return .cmdComma }
            return nil
        }
        // ⌘/⌃ 없이 글자를 만드는 키는 검색창 입력이다
        if modifiers.isDisjoint(with: [.command, .control]),
           let characters, let scalar = characters.unicodeScalars.first,
           !isControl(scalar) {
            return .textInput
        }
        return nil
    }

    /// 글자(ASCII)로 먼저 판별해 Dvorak 등 배열을 따른다.
    /// 한글 등 ASCII 가 아닌 입력 소스이거나 글자가 없을 때만 키 코드로 판별한다 (앱의 편집 단축키 · ⌘W 와 같은 규칙).
    private static func isComma(keyCode: UInt16, characters: String?) -> Bool {
        if let characters, !characters.isEmpty, characters.allSatisfy(\.isASCII) {
            return characters == ","
        }
        return keyCode == KeyCode.comma
    }

    /// C0/C1 제어 문자와 기능 키 영역(U+F700~U+F8FF)
    private static func isControl(_ scalar: Unicode.Scalar) -> Bool {
        scalar.value < 0x20 || (0x7F...0x9F).contains(scalar.value) || (0xF700...0xF8FF).contains(scalar.value)
    }
}
