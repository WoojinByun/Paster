/// 패널의 종류 필터. 검색어와 함께(AND) 두 칼럼에 모두 적용한다.
public enum KindFilter: String, CaseIterable, Sendable {
    case all
    case image
    case files
    case text

    /// 조회에 넘길 종류. `all` 이면 nil (거르지 않음).
    public var kind: ClipKind? {
        switch self {
        case .all: nil
        case .image: .image
        case .files: .files
        case .text: .text
        }
    }

    /// 칼럼 제목 옆에 붙일 이름. `all` 이면 아무것도 붙이지 않는다.
    public var label: String? {
        switch self {
        case .all: nil
        case .image: "이미지"
        case .files: "파일"
        case .text: "텍스트"
        }
    }
}
