/// 설정에서 바꿀 수 있는 패널 단축키의 동작. 전역 단축키가 아니라 패널이 열려 있을 때만 쓴다.
public enum PanelAction: String, CaseIterable, Codable, Sendable {
    case togglePin
    case showAll
    case imagesOnly
    case filesOnly
    case textOnly

    /// 설정 화면의 행 이름
    public var title: String {
        switch self {
        case .togglePin: "고정/해제"
        case .showAll: "전체 보기"
        case .imagesOnly: "이미지만"
        case .filesOnly: "파일만"
        case .textOnly: "텍스트만"
        }
    }

    /// ⌘ 가 아니라 ⌃ 를 쓴다. ⌘A 는 검색창 전체 선택으로 남겨야 하기 때문이다
    public var defaultShortcut: PanelShortcut {
        typealias Code = PanelShortcut.KeyCode
        return switch self {
        case .togglePin: PanelShortcut(keyCode: Code.p, modifiers: .control)
        case .showAll: PanelShortcut(keyCode: Code.a, modifiers: .control)
        case .imagesOnly: PanelShortcut(keyCode: Code.i, modifiers: .control)
        case .filesOnly: PanelShortcut(keyCode: Code.f, modifiers: .control)
        case .textOnly: PanelShortcut(keyCode: Code.t, modifiers: .control)
        }
    }

    /// 리듀서에 넣을 키
    public var panelKey: PanelKey {
        switch self {
        case .togglePin: .togglePin
        case .showAll: .setFilter(.all)
        case .imagesOnly: .setFilter(.image)
        case .filesOnly: .setFilter(.files)
        case .textOnly: .setFilter(.text)
        }
    }
}

extension KeyModifiers: Codable {}

/// 물리 키 코드 + 수정 키. 키 코드로 저장해 입력 소스(한글 등)와 무관하게 같은 키를 가리킨다.
public struct PanelShortcut: Hashable, Codable, Sendable {
    public var keyCode: UInt16
    public var modifiers: KeyModifiers

    public init(keyCode: UInt16, modifiers: KeyModifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    /// Carbon kVK_ANSI_* 중 기본값 · 표시에 쓰는 것
    public enum KeyCode {
        public static let a: UInt16 = 0
        public static let f: UInt16 = 3
        public static let t: UInt16 = 17
        public static let i: UInt16 = 34
        public static let p: UInt16 = 35
    }

    /// keyDown 이 이 단축키인지. 수정 키는 정확히 같아야 한다.
    /// 키 코드가 같거나, 글자가 이 키의 ANSI 글자와 같으면 맞다 (예전 ⌘P 와 같은 규칙: 한글 입력 소스는 키 코드, Dvorak 등은 글자로 맞는다).
    public func matches(keyCode: UInt16, modifiers: KeyModifiers, characters: String?) -> Bool {
        guard modifiers == self.modifiers else { return false }
        if keyCode == self.keyCode { return true }
        // 글자 판별은 알파벳만. 숫자 · 기호는 ⇧ 에 따라 글자가 바뀌어 다른 키와 엉킬 수 있다
        guard let letter = Self.ansiLetters[self.keyCode], let characters else { return false }
        return characters.lowercased() == letter
    }

    /// ⌃⌥⇧⌘ + 키 이름. `keyName` 이 없으면 US 배열 기준 이름을 쓴다.
    public func displayString(keyName: String? = nil) -> String {
        modifiers.symbols + (keyName ?? Self.fallbackKeyName(for: keyCode))
    }

    /// 글자가 없는 키의 이름. 자판 배열과 무관하다
    public static func specialKeyName(for keyCode: UInt16) -> String? {
        specialKeyNames[keyCode]
    }

    /// 현재 자판 배열에서 이름을 얻지 못했을 때 쓰는 US 배열 기준 이름.
    public static func fallbackKeyName(for keyCode: UInt16) -> String {
        if let special = specialKeyNames[keyCode] { return special }
        if let character = ansiCharacters[keyCode] { return character.uppercased() }
        return "#\(keyCode)"
    }

    private static let specialKeyNames: [UInt16: String] = [
        36: "↩", 76: "⌤", 48: "⇥", 49: "Space", 51: "⌫", 117: "⌦", 53: "⎋",
        123: "←", 124: "→", 125: "↓", 126: "↑",
        115: "↖", 119: "↘", 116: "⇞", 121: "⇟",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
    ]

    /// kVK_ANSI_* → US 배열 글자
    private static let ansiCharacters: [UInt16: String] = {
        var table = ansiLetters
        let others: [UInt16: String] = [
            18: "1", 19: "2", 20: "3", 21: "4", 23: "5", 22: "6", 26: "7", 28: "8", 25: "9", 29: "0",
            24: "=", 27: "-", 30: "]", 33: "[", 39: "'", 41: ";", 42: "\\", 43: ",", 44: "/", 47: ".", 50: "`",
        ]
        table.merge(others) { current, _ in current }
        return table
    }()

    private static let ansiLetters: [UInt16: String] = [
        0: "a", 11: "b", 8: "c", 2: "d", 14: "e", 3: "f", 5: "g", 4: "h", 34: "i", 38: "j", 40: "k", 37: "l", 46: "m",
        45: "n", 31: "o", 35: "p", 12: "q", 15: "r", 1: "s", 17: "t", 32: "u", 9: "v", 13: "w", 7: "x", 16: "y", 6: "z",
    ]
}

extension KeyModifiers {
    /// macOS 메뉴와 같은 순서 (⌃⌥⇧⌘)
    public var symbols: String {
        var result = ""
        if contains(.control) { result += "⌃" }
        if contains(.option) { result += "⌥" }
        if contains(.shift) { result += "⇧" }
        if contains(.command) { result += "⌘" }
        return result
    }
}

/// 단축키를 바꿀 수 없는 이유.
public enum PanelShortcutError: Equatable, Sendable {
    /// ⌃ 나 ⌘ 없이는 검색창 글자 입력이 된다
    case needsModifier
    /// 패널이 이미 쓰는 고정 키 (⌘1~9, ⌘,, 화살표, Esc 등)
    case reserved
    /// 다른 패널 단축키와 겹친다
    case conflict(PanelAction)
    /// 패널 열기 (전역) 단축키와 겹친다
    case globalHotkey

    public var message: String {
        switch self {
        case .needsModifier: "⌃ 또는 ⌘ 를 함께 눌러 주세요"
        case .reserved: "패널 기본 키라 쓸 수 없습니다"
        case let .conflict(action): "'\(action.title)' 에 이미 쓰고 있습니다"
        case .globalHotkey: "패널 열기 단축키와 겹칩니다"
        }
    }
}

/// 패널 단축키 묶음. 빠진 동작은 기본값을 쓴다.
public struct PanelShortcuts: Equatable, Sendable {
    private var bindings: [PanelAction: PanelShortcut]

    public static let `default` = PanelShortcuts(bindings: [:])

    private init(bindings: [PanelAction: PanelShortcut]) {
        self.bindings = bindings
    }

    public subscript(action: PanelAction) -> PanelShortcut {
        get { bindings[action] ?? action.defaultShortcut }
        set { bindings[action] = newValue }
    }

    /// 기본값과 같은지 (동작마다 비교한다)
    public var isDefault: Bool {
        PanelAction.allCases.allSatisfy { self[$0] == $0.defaultShortcut }
    }

    public static func == (lhs: PanelShortcuts, rhs: PanelShortcuts) -> Bool {
        PanelAction.allCases.allSatisfy { lhs[$0] == rhs[$0] }
    }

    /// keyDown 에 맞는 동작. 앞에 있는 동작이 먼저다.
    public func action(keyCode: UInt16, modifiers: KeyModifiers, characters: String?) -> PanelAction? {
        PanelAction.allCases.first { self[$0].matches(keyCode: keyCode, modifiers: modifiers, characters: characters) }
    }

    /// `action` 에 `shortcut` 을 지정할 수 있는지 확인한다. 같은 동작에 다시 지정하는 것은 괜찮다.
    /// - Parameter globalHotkey: 패널 열기 단축키. 전역 단축키가 먼저 받아 패널 단축키가 동작하지 않는다
    public func validate(_ shortcut: PanelShortcut, for action: PanelAction, globalHotkey: PanelShortcut? = nil) -> PanelShortcutError? {
        guard !shortcut.modifiers.isDisjoint(with: [.control, .command]) else { return .needsModifier }
        if Self.isReserved(shortcut) { return .reserved }
        if let other = PanelAction.allCases.first(where: { $0 != action && self[$0] == shortcut }) {
            return .conflict(other)
        }
        if shortcut == globalHotkey { return .globalHotkey }
        return nil
    }

    /// 수정 키와 상관없이 패널 이동 · 편집에 쓰는 키: Enter, Tab, ⌫, ⌦, Esc, 화살표, PageUp/Down, Home/End
    static let reservedKeyCodes: Set<UInt16> = {
        typealias Code = PanelKeyMapper.KeyCode
        return [Code.returnKey, Code.keypadEnter, Code.tab, Code.delete, 117, Code.escape,
                Code.leftArrow, Code.rightArrow, Code.upArrow, Code.downArrow,
                Code.home, Code.end, Code.pageUp, Code.pageDown]
    }()

    /// 검색창 편집 · 앱 메뉴 단축키: ⌘X ⌘C ⌘V ⌘A ⌘Z ⇧⌘Z ⌘Q ⌘W (kVK_ANSI_*)
    static let reservedCombos: Set<PanelShortcut> = [
        PanelShortcut(keyCode: 7, modifiers: .command),
        PanelShortcut(keyCode: 8, modifiers: .command),
        PanelShortcut(keyCode: 9, modifiers: .command),
        PanelShortcut(keyCode: 0, modifiers: .command),
        PanelShortcut(keyCode: 6, modifiers: .command),
        PanelShortcut(keyCode: 6, modifiers: [.shift, .command]),
        PanelShortcut(keyCode: 12, modifiers: .command),
        PanelShortcut(keyCode: 13, modifiers: .command),
    ]

    static func isReserved(_ shortcut: PanelShortcut) -> Bool {
        if reservedKeyCodes.contains(shortcut.keyCode) || reservedCombos.contains(shortcut) { return true }
        // ⌘1~9 · ⌘, 처럼 매퍼가 고정으로 처리하는 키
        let fixed = PanelKeyMapper.fixedKey(keyCode: shortcut.keyCode, modifiers: shortcut.modifiers, characters: nil)
        return fixed != nil && fixed != .textInput
    }
}

/// 동작 이름(rawValue) → 단축키 JSON 객체로 저장한다. 모르는 동작은 버리고, 빠진 동작은 기본값을 쓴다.
extension PanelShortcuts: Codable {
    public init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode([String: PanelShortcut].self)
        var bindings: [PanelAction: PanelShortcut] = [:]
        for (key, shortcut) in raw {
            if let action = PanelAction(rawValue: key) { bindings[action] = shortcut }
        }
        self.init(bindings: bindings)
    }

    public func encode(to encoder: any Encoder) throws {
        var raw: [String: PanelShortcut] = [:]
        for action in PanelAction.allCases { raw[action.rawValue] = self[action] }
        var container = encoder.singleValueContainer()
        try container.encode(raw)
    }
}
