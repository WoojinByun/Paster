import Foundation
import Testing
@testable import PasterCore

/// 패널 단축키 (고정/해제 · 종류 필터): 기본값, 매핑, 검증, 저장.
struct PanelShortcutTests {
    typealias Code = PanelKeyMapper.KeyCode

    func key(_ code: UInt16, _ modifiers: KeyModifiers, _ characters: String?, _ shortcuts: PanelShortcuts = .default) -> PanelKey? {
        PanelKeyMapper.key(keyCode: code, modifiers: modifiers, characters: characters, shortcuts: shortcuts)
    }

    // 기본값

    @Test func defaultsUseControl() {
        #expect(key(35, .control, "p") == .togglePin)
        #expect(key(0, .control, "a") == .setFilter(.all))
        #expect(key(34, .control, "i") == .setFilter(.image))
        #expect(key(3, .control, "f") == .setFilter(.files))
        #expect(key(17, .control, "t") == .setFilter(.text))
    }

    @Test func defaultsMatchByKeyCodeUnderKoreanInput() {
        #expect(key(35, .control, "ㅔ") == .togglePin)
        #expect(key(0, .control, "ㅁ") == .setFilter(.all))
        #expect(key(34, .control, "ㅑ") == .setFilter(.image))
        #expect(key(3, .control, "ㄹ") == .setFilter(.files))
        #expect(key(17, .control, "ㅅ") == .setFilter(.text))
        #expect(key(35, .control, nil) == .togglePin)
    }

    @Test func defaultsMatchByLetterOnOtherLayouts() {
        // Dvorak 의 P 는 다른 물리 키에 있다
        #expect(key(15, .control, "p") == .togglePin)
        #expect(key(15, .control, "P") == .togglePin)
    }

    @Test func commandLettersAreLeftForTheSearchField() {
        // ⌘A 는 검색창 전체 선택, ⌘P 는 더 이상 고정이 아니다
        #expect(key(0, .command, "a") == nil)
        #expect(key(35, .command, "p") == nil)
        #expect(key(3, .command, "f") == nil)
    }

    @Test func modifiersMustMatchExactly() {
        #expect(key(35, [.control, .shift], "P") == nil)
        #expect(key(0, [.control, .option], "a") == nil)
        #expect(key(0, [], "a") == .textInput)
    }

    // 바꾼 단축키

    @Test func reboundShortcutsAreUsed() {
        var shortcuts = PanelShortcuts.default
        shortcuts[.togglePin] = PanelShortcut(keyCode: 35, modifiers: .command)
        shortcuts[.imagesOnly] = PanelShortcut(keyCode: 34, modifiers: [.control, .shift])
        #expect(key(35, .command, "p", shortcuts) == .togglePin)
        #expect(key(35, .command, "ㅔ", shortcuts) == .togglePin)
        #expect(key(35, .control, "p", shortcuts) == nil)
        #expect(key(34, [.control, .shift], "I", shortcuts) == .setFilter(.image))
        #expect(key(34, .control, "i", shortcuts) == nil)
        // 바꾸지 않은 동작은 기본값 그대로
        #expect(key(3, .control, "f", shortcuts) == .setFilter(.files))
    }

    @Test func fixedKeysWinOverStoredBindings() {
        // 설정이 막지만, 저장된 값이 고정 키와 겹쳐도 고정 동작이 먼저다
        var shortcuts = PanelShortcuts.default
        shortcuts[.textOnly] = PanelShortcut(keyCode: 18, modifiers: .command)
        #expect(key(18, .command, "1", shortcuts) == .cmdNumber(1))
    }

    // 검증

    @Test func defaultsAreValid() {
        let shortcuts = PanelShortcuts.default
        for action in PanelAction.allCases {
            #expect(shortcuts.validate(action.defaultShortcut, for: action) == nil)
        }
        #expect(Set(PanelAction.allCases.map(\.defaultShortcut)).count == PanelAction.allCases.count)
    }

    @Test func needsControlOrCommand() {
        let shortcuts = PanelShortcuts.default
        #expect(shortcuts.validate(PanelShortcut(keyCode: 35, modifiers: []), for: .togglePin) == .needsModifier)
        #expect(shortcuts.validate(PanelShortcut(keyCode: 35, modifiers: .shift), for: .togglePin) == .needsModifier)
        #expect(shortcuts.validate(PanelShortcut(keyCode: 35, modifiers: .option), for: .togglePin) == .needsModifier)
        #expect(shortcuts.validate(PanelShortcut(keyCode: 35, modifiers: .command), for: .togglePin) == nil)
        #expect(shortcuts.validate(PanelShortcut(keyCode: 35, modifiers: [.control, .option]), for: .togglePin) == nil)
    }

    @Test(arguments: [
        PanelShortcut(keyCode: 18, modifiers: .command), // ⌘1
        PanelShortcut(keyCode: 25, modifiers: .command), // ⌘9
        PanelShortcut(keyCode: Code.comma, modifiers: .command),
        PanelShortcut(keyCode: Code.delete, modifiers: .command),
        PanelShortcut(keyCode: Code.returnKey, modifiers: .command),
        PanelShortcut(keyCode: Code.returnKey, modifiers: .control),
        PanelShortcut(keyCode: Code.upArrow, modifiers: [.option, .command]),
        PanelShortcut(keyCode: Code.downArrow, modifiers: .control),
        PanelShortcut(keyCode: Code.escape, modifiers: .control),
        PanelShortcut(keyCode: Code.tab, modifiers: .control),
        PanelShortcut(keyCode: Code.pageDown, modifiers: .command),
        PanelShortcut(keyCode: Code.home, modifiers: .control),
        PanelShortcut(keyCode: 0, modifiers: .command), // ⌘A
        PanelShortcut(keyCode: 8, modifiers: .command), // ⌘C
        PanelShortcut(keyCode: 6, modifiers: [.shift, .command]), // ⇧⌘Z
        PanelShortcut(keyCode: 12, modifiers: .command), // ⌘Q
    ])
    func fixedPanelKeysAreReserved(shortcut: PanelShortcut) {
        #expect(PanelShortcuts.default.validate(shortcut, for: .togglePin) == .reserved)
    }

    @Test func otherDigitsAndLettersWithCommandAreAllowed() {
        // ⌘0 은 ⌘숫자 범위(1~9) 밖, ⌃1 은 ⌘ 가 아니다
        #expect(PanelShortcuts.default.validate(PanelShortcut(keyCode: 29, modifiers: .command), for: .showAll) == nil)
        #expect(PanelShortcuts.default.validate(PanelShortcut(keyCode: 18, modifiers: .control), for: .showAll) == nil)
    }

    @Test func conflictsWithAnotherActionAreRejected() {
        let shortcuts = PanelShortcuts.default
        #expect(shortcuts.validate(PanelAction.imagesOnly.defaultShortcut, for: .togglePin) == .conflict(.imagesOnly))
        // 같은 동작에 같은 키를 다시 지정하는 것은 괜찮다
        #expect(shortcuts.validate(PanelAction.togglePin.defaultShortcut, for: .togglePin) == nil)
    }

    @Test func conflictWithGlobalHotkeyIsRejected() {
        let hotkey = PanelShortcut(keyCode: 9, modifiers: [.control, .option, .command])
        #expect(PanelShortcuts.default.validate(hotkey, for: .togglePin, globalHotkey: hotkey) == .globalHotkey)
        #expect(PanelShortcuts.default.validate(hotkey, for: .togglePin, globalHotkey: nil) == nil)
    }

    @Test func errorMessagesAreShort() {
        #expect(PanelShortcutError.conflict(.filesOnly).message == "'파일만' 에 이미 쓰고 있습니다")
        #expect(!PanelShortcutError.reserved.message.isEmpty)
    }

    // 표시

    @Test func displayUsesStandardGlyphOrder() {
        let shortcut = PanelShortcut(keyCode: 35, modifiers: [.command, .shift, .option, .control])
        #expect(shortcut.displayString() == "⌃⌥⇧⌘P")
        #expect(PanelAction.togglePin.defaultShortcut.displayString() == "⌃P")
        #expect(PanelShortcut(keyCode: 35, modifiers: .control).displayString(keyName: "R") == "⌃R")
    }

    @Test func fallbackKeyNames() {
        #expect(PanelShortcut.fallbackKeyName(for: 0) == "A")
        #expect(PanelShortcut.fallbackKeyName(for: 18) == "1")
        #expect(PanelShortcut.fallbackKeyName(for: 43) == ",")
        #expect(PanelShortcut.fallbackKeyName(for: 122) == "F1")
        #expect(PanelShortcut.fallbackKeyName(for: 49) == "Space")
        #expect(PanelShortcut.fallbackKeyName(for: 200) == "#200")
        #expect(PanelShortcut.specialKeyName(for: 0) == nil)
    }

    // 저장

    @Test func defaultWhenNothingSaved() {
        let settings = PasterSettings(store: InMemorySettingsStore())
        #expect(settings.panelShortcuts == .default)
        #expect(settings.panelShortcuts.isDefault)
    }

    @Test func persistsAsJSON() throws {
        let store = InMemorySettingsStore()
        let settings = PasterSettings(store: store)
        var shortcuts = PanelShortcuts.default
        shortcuts[.textOnly] = PanelShortcut(keyCode: 17, modifiers: [.control, .shift])
        settings.panelShortcuts = shortcuts
        #expect(settings.panelShortcuts == shortcuts)
        #expect(!settings.panelShortcuts.isDefault)

        let data = try #require(store.data(forKey: PasterSettings.Key.panelShortcuts))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: [String: Int]])
        #expect(json["textOnly"] == ["keyCode": 17, "modifiers": 12])
        #expect(json.count == PanelAction.allCases.count)
    }

    @Test func missingAndUnknownActionsFallBackToDefaults() {
        let store = InMemorySettingsStore()
        let json = #"{"togglePin":{"keyCode":35,"modifiers":1},"someFutureAction":{"keyCode":1,"modifiers":8}}"#
        store.set(Data(json.utf8), forKey: PasterSettings.Key.panelShortcuts)
        let shortcuts = PasterSettings(store: store).panelShortcuts
        #expect(shortcuts[.togglePin] == PanelShortcut(keyCode: 35, modifiers: .command))
        #expect(shortcuts[.imagesOnly] == PanelAction.imagesOnly.defaultShortcut)
    }

    @Test func garbageFallsBackToDefaults() {
        let store = InMemorySettingsStore()
        store.set(Data("not json".utf8), forKey: PasterSettings.Key.panelShortcuts)
        #expect(PasterSettings(store: store).panelShortcuts == .default)
    }

    @Test func settingDefaultsBackRestoresDefault() {
        let settings = PasterSettings(store: InMemorySettingsStore())
        var shortcuts = PanelShortcuts.default
        shortcuts[.showAll] = PanelShortcut(keyCode: 0, modifiers: [.control, .command])
        settings.panelShortcuts = shortcuts
        settings.panelShortcuts = .default
        #expect(settings.panelShortcuts.isDefault)
    }
}
