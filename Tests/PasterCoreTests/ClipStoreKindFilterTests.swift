import Foundation
import Testing
@testable import PasterCore

/// 패널의 종류 필터: 두 칼럼 모두, 검색어와 AND.
struct ClipStoreKindFilterTests {
    let store: ClipStore
    let later = Fixtures.now.addingTimeInterval(60)

    init() throws {
        store = try Fixtures.makeStore()
        try Fixtures.save(Fixtures.textClip("보고서 초안"), in: store)
        try Fixtures.save(Fixtures.filesClip(["/Users/me/분기 보고서.pdf"]), in: store)
        try Fixtures.save(Fixtures.imageClip(seed: 1), in: store)
        try Fixtures.save(Fixtures.imageClip(seed: 2, source: Fixtures.safari), in: store)
    }

    func kinds(_ kind: ClipKind?, query: String = "") throws -> [ClipKind] {
        try store.fetchUnpinned(matching: query, kind: kind, settings: .default, now: later).map(\.kind)
    }

    @Test func nilKindReturnsEverything() throws {
        #expect(try kinds(nil).count == 4)
    }

    @Test func eachKindOnly() throws {
        #expect(try kinds(.image) == [.image, .image])
        #expect(try kinds(.files) == [.files])
        #expect(try kinds(.text) == [.text])
    }

    @Test func combinesWithQuery() throws {
        #expect(try kinds(.text, query: "보고서") == [.text])
        #expect(try kinds(.files, query: "보고서") == [.files])
        #expect(try kinds(.image, query: "보고서").isEmpty)
        #expect(try kinds(.image, query: "Safari") == [.image])
    }

    @Test func pinnedColumnIsFilteredToo() throws {
        let ids = try store.fetchUnpinned(settings: .default, now: later).compactMap(\.id)
        for id in ids { try store.pin(id: id, now: later) }
        #expect(try store.fetchPinned().count == 4)
        #expect(try store.fetchPinned(kind: .image).map(\.kind) == [.image, .image])
        #expect(try store.fetchPinned(matching: "보고서", kind: .files).map(\.kind) == [.files])
        #expect(try store.fetchPinned(matching: "보고서", kind: .image).isEmpty)
    }

    @Test func filterMapsToKind() {
        #expect(KindFilter.all.kind == nil)
        #expect(KindFilter.image.kind == .image)
        #expect(KindFilter.files.kind == .files)
        #expect(KindFilter.text.kind == .text)
        #expect(KindFilter.all.label == nil)
        #expect(KindFilter.image.label == "이미지")
    }
}
