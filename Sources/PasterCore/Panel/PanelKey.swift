/// 리듀서 입력. 키 입력과 마우스 클릭을 함께 다룬다.
public enum PanelKey: Equatable, Sendable {
    case up
    case down
    case left
    case right
    case enter
    case shiftEnter
    case cmdEnter
    /// ⌘1~9 (1부터 시작)
    case cmdNumber(Int)
    /// 고정 / 해제 (기본 ⌃P, 설정에서 변경)
    case togglePin
    /// 종류 필터 (기본 ⌃A 전체 · ⌃I 이미지 · ⌃F 파일 · ⌃T 텍스트, 설정에서 변경)
    case setFilter(KindFilter)
    case optCmdUp
    case optCmdDown
    /// PageUp (fn+↑) / PageDown (fn+↓): `PanelState.pageSize` 행씩 이동
    case pageUp
    case pageDown
    /// Home (fn+←) / End (fn+→): 맨 처음 / 맨 끝 항목
    case home
    case end
    case cmdDelete
    /// ⌘, : 설정 창 열기
    case cmdComma
    case escape
    /// 글자 입력 · ⌫ 등 검색창 편집 키
    case textInput
    /// 클릭: 그 행을 선택하고 바로 붙여넣는다 (Enter 와 같음)
    case click(PanelColumn, Int)
    /// 마우스를 실제로 움직여 행 위에 올림: 그 행을 선택하고 칼럼으로 포커스를 옮긴다
    case hover(PanelColumn, Int)
}

/// 리듀서 출력 중 상태 변경 외의 동작.
public enum PanelEffect: Equatable, Sendable {
    /// 이벤트를 소비하지 않고 검색창으로 흘려보낸다.
    case passThrough
    case paste(PanelColumn, index: Int, mode: PasteMode)
    /// 고정 / 해제
    case togglePin(PanelColumn, index: Int)
    case movePinned(index: Int, direction: MoveDirection)
    case delete(PanelColumn, index: Int)
    case close
    /// ⌘, : 패널을 닫고 설정 창을 연다
    case openSettings
}
