import Foundation

/// 설정이 쓰는 키-값 저장소. 앱은 UserDefaults, 테스트는 메모리 저장소를 쓴다.
public protocol SettingsStore: AnyObject, Sendable {
    func data(forKey key: String) -> Data?
    func stringArray(forKey key: String) -> [String]?
    func string(forKey key: String) -> String?
    func object(forKey key: String) -> Any?
    func set(_ value: Any?, forKey key: String)
}

extension UserDefaults: SettingsStore {}

/// 저장소(기본값은 UserDefaults)에 저장하는 설정.
public struct PasterSettings: Sendable {
    public enum Key {
        public static let retention = "retention"
        public static let excludedBundleIDs = "excludedBundleIDs"
        public static let lastPurgeDay = "lastPurgeDay"
        public static let panelShortcuts = "panelShortcuts"
        public static let imageZoomPercent = "imageZoomPercent"
    }

    private let store: any SettingsStore

    public init(store: any SettingsStore = UserDefaults.standard) {
        self.store = store
    }

    public var retention: RetentionSettings {
        get {
            guard let data = store.data(forKey: Key.retention),
                  let settings = try? JSONDecoder().decode(RetentionSettings.self, from: data)
            else { return .default }
            return settings
        }
        nonmutating set {
            store.set(try? JSONEncoder().encode(newValue), forKey: Key.retention)
        }
    }

    /// 패널 단축키 (고정/해제 · 종류 필터). 읽을 수 없으면 기본값, 빠진 동작은 그 동작의 기본값을 쓴다.
    public var panelShortcuts: PanelShortcuts {
        get {
            guard let data = store.data(forKey: Key.panelShortcuts),
                  let shortcuts = try? JSONDecoder().decode(PanelShortcuts.self, from: data)
            else { return .default }
            return shortcuts
        }
        nonmutating set {
            store.set(try? JSONEncoder().encode(newValue), forKey: Key.panelShortcuts)
        }
    }

    /// 이미지 크게 보기 창의 최대 크기: 화면 보이는 영역의 가로 · 세로 각각 몇 % 까지 (정수 %)
    public static let imageZoomPercentRange = 10...100
    public static let defaultImageZoomPercent = 70

    /// 없거나 숫자가 아니면 기본값, 범위를 벗어나면 범위 끝으로 맞춘다. 저장할 때도 범위로 맞춘다.
    public var imageZoomPercent: Int {
        get {
            guard let value = store.object(forKey: Key.imageZoomPercent) as? Int else { return Self.defaultImageZoomPercent }
            return Self.clampImageZoomPercent(value)
        }
        nonmutating set {
            store.set(Self.clampImageZoomPercent(newValue), forKey: Key.imageZoomPercent)
        }
    }

    static func clampImageZoomPercent(_ value: Int) -> Int {
        min(max(value, imageZoomPercentRange.lowerBound), imageZoomPercentRange.upperBound)
    }

    /// 캡처하지 않을 앱의 bundle id. 정렬해서 저장한다.
    public var excludedBundleIDs: [String] {
        get { store.stringArray(forKey: Key.excludedBundleIDs) ?? [] }
        nonmutating set { store.set(Array(Set(newValue)).sorted(), forKey: Key.excludedBundleIDs) }
    }

    /// 마지막으로 정리한 로컬 날짜 (`yyyy-MM-dd`).
    public var lastPurgeDay: String? {
        get { store.string(forKey: Key.lastPurgeDay) }
        nonmutating set { store.set(newValue, forKey: Key.lastPurgeDay) }
    }

    /// 현재 설정으로 만든 캡처 규칙.
    public func makeCapture() -> ClipCapture {
        ClipCapture(excludedBundleIDs: Set(excludedBundleIDs), enabledKinds: retention.enabledKinds)
    }
}
