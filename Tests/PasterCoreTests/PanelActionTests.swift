import Testing
@testable import PasterCore

/// 스펙 8.4절 키 표.
struct PanelActionTests {
    let search = PanelState(focus: .search, clipboardCount: 3, pinnedCount: 2, clipboardIndex: 1)
    let clipboard = PanelState(focus: .clipboard, clipboardCount: 3, pinnedCount: 2, clipboardIndex: 2)
    let pinned = PanelState(focus: .pinned, clipboardCount: 3, pinnedCount: 3, pinnedIndex: 1)

    func effect(_ state: PanelState, _ key: PanelKey) -> PanelEffect? {
        PanelReducer.reduce(state, key).1
    }

    // ⌘,

    @Test func cmdCommaOpensSettingsFromAnyFocus() {
        for state in [search, clipboard, pinned] {
            let (next, effect) = PanelReducer.reduce(state, .cmdComma)
            #expect(effect == .openSettings)
            #expect(next == state)
        }
    }

    // Enter / ⇧Enter / ⌘Enter

    @Test func enterPastesFocusedSelectionFormatted() {
        #expect(effect(clipboard, .enter) == .paste(.clipboard, index: 2, mode: .formatted))
        #expect(effect(pinned, .enter) == .paste(.pinned, index: 1, mode: .formatted))
    }

    @Test func enterInSearchPastesClipboardSelection() {
        #expect(effect(search, .enter) == .paste(.clipboard, index: 1, mode: .formatted))
    }

    @Test func shiftEnterPastesPlainText() {
        #expect(effect(clipboard, .shiftEnter) == .paste(.clipboard, index: 2, mode: .plainText))
        #expect(effect(search, .shiftEnter) == .paste(.clipboard, index: 1, mode: .plainText))
    }

    @Test func cmdEnterCopiesOnly() {
        #expect(effect(pinned, .cmdEnter) == .paste(.pinned, index: 1, mode: .copyOnly))
        #expect(effect(search, .cmdEnter) == .paste(.clipboard, index: 1, mode: .copyOnly))
    }

    @Test func enterWithNothingToPasteDoesNothing() {
        #expect(effect(PanelState(), .enter) == nil)
    }

    @Test func clickSelectsAndPastesTheClickedRow() {
        let (state, effect) = PanelReducer.reduce(search, .click(.pinned, 0))
        #expect(effect == .paste(.pinned, index: 0, mode: .formatted))
        #expect(state.focus == .pinned)
        #expect(state.pinnedIndex == 0)
    }

    @Test func clickPastesClickedRowEvenIfAnotherIsSelected() {
        // 키보드로 다른 행을 골라 둔 상태여도 클릭한 행을 붙여넣는다
        let (state, effect) = PanelReducer.reduce(clipboard, .click(.clipboard, 0))
        #expect(effect == .paste(.clipboard, index: 0, mode: .formatted))
        #expect(state.clipboardIndex == 0)
    }

    @Test func clickOutOfRangeDoesNothing() {
        #expect(PanelReducer.reduce(clipboard, .click(.pinned, 9)) == (clipboard, nil))
    }

    // ⌘1~9

    @Test func cmdNumberPastesNthItemOfFocusedColumn() {
        #expect(effect(clipboard, .cmdNumber(1)) == .paste(.clipboard, index: 0, mode: .formatted))
        #expect(effect(pinned, .cmdNumber(3)) == .paste(.pinned, index: 2, mode: .formatted))
    }

    @Test func cmdNumberInSearchUsesClipboard() {
        #expect(effect(search, .cmdNumber(2)) == .paste(.clipboard, index: 1, mode: .formatted))
    }

    @Test func cmdNumberBeyondCountDoesNothing() {
        #expect(effect(clipboard, .cmdNumber(4)) == nil)
        #expect(effect(search, .cmdNumber(9)) == nil)
    }

    // 고정 / 해제 (기본 ⌃P)

    @Test func togglePinTogglesPinOfSelection() {
        #expect(effect(clipboard, .togglePin) == .togglePin(.clipboard, index: 2))
        #expect(effect(pinned, .togglePin) == .togglePin(.pinned, index: 1))
    }

    @Test func togglePinInSearchDoesNothing() {
        #expect(PanelReducer.reduce(search, .togglePin) == (search, nil))
    }

    // ⌥⌘↑ / ↓

    @Test func optCmdArrowsReorderPinnedAndFollowTheItem() {
        let (up, upEffect) = PanelReducer.reduce(pinned, .optCmdUp)
        #expect(upEffect == .movePinned(index: 1, direction: .up))
        #expect(up.pinnedIndex == 0)

        let (down, downEffect) = PanelReducer.reduce(pinned, .optCmdDown)
        #expect(downEffect == .movePinned(index: 1, direction: .down))
        #expect(down.pinnedIndex == 2)
    }

    @Test func optCmdArrowsStopAtEdges() {
        var top = pinned
        top.pinnedIndex = 0
        #expect(effect(top, .optCmdUp) == nil)
        var bottom = pinned
        bottom.pinnedIndex = 2
        #expect(effect(bottom, .optCmdDown) == nil)
    }

    @Test func optCmdArrowsDoNothingWhileSearching() {
        var filtered = pinned
        filtered.query = "abc"
        #expect(PanelReducer.reduce(filtered, .optCmdUp) == (filtered, nil))
        #expect(PanelReducer.reduce(filtered, .optCmdDown) == (filtered, nil))
    }

    @Test func optCmdArrowsDoNothingWhileKindFilterIsOn() {
        var filtered = pinned
        filtered.filter = .image
        #expect(PanelReducer.reduce(filtered, .optCmdUp) == (filtered, nil))
        #expect(PanelReducer.reduce(filtered, .optCmdDown) == (filtered, nil))
    }

    @Test func optCmdArrowsOnlyWorkInPinned() {
        #expect(effect(clipboard, .optCmdUp) == nil)
        #expect(effect(search, .optCmdDown) == nil)
    }

    // ⌘⌫

    @Test func cmdDeleteDeletesSelection() {
        #expect(effect(clipboard, .cmdDelete) == .delete(.clipboard, index: 2))
        #expect(effect(pinned, .cmdDelete) == .delete(.pinned, index: 1))
    }

    @Test func cmdDeleteInSearchEditsText() {
        #expect(effect(search, .cmdDelete) == .passThrough)
    }

    // Esc

    @Test func escapeClearsQueryFirst() {
        var state = clipboard
        state.query = "abc"
        let (next, effect) = PanelReducer.reduce(state, .escape)
        #expect(next.query == "")
        #expect(next.focus == .search)
        #expect(next.clipboardIndex == 0)
        #expect(effect == nil)
    }

    @Test func escapeWithEmptyQueryCloses() {
        #expect(effect(search, .escape) == .close)
        #expect(effect(pinned, .escape) == .close)
    }
}
