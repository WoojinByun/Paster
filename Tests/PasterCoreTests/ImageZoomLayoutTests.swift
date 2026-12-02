import CoreGraphics
import Testing
@testable import PasterCore

struct ImageZoomLayoutTests {
    let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    var center: CGPoint { CGPoint(x: screen.midX, y: screen.midY) }

    func frame(_ width: CGFloat, _ height: CGFloat, scale: CGFloat = 1, at point: CGPoint? = nil) -> CGRect? {
        ImageZoomLayout.frame(pixelSize: CGSize(width: width, height: height), scale: scale, visibleFrame: screen, center: point ?? center)
    }

    @Test func smallImageShowsAtOriginalPointSize() throws {
        // 2x 화면의 800x400 px = 400x200 pt (한도 1008x630 안)
        let rect = try #require(frame(800, 400, scale: 2))
        #expect(rect.size == CGSize(width: 400, height: 200))
        #expect(rect.midX == center.x)
        #expect(rect.midY == center.y)
    }

    @Test func wideImageIsLimitedTo70PercentOfScreenWidth() throws {
        let rect = try #require(frame(4000, 1000))
        // 가로 1008 (화면 1440 의 70%) 에 맞춘다 (비율 4:1)
        #expect(rect.size == CGSize(width: 1008, height: 252))
    }

    @Test func tallImageIsLimitedTo70PercentOfScreenHeight() throws {
        let rect = try #require(frame(1000, 4000))
        // 세로 630 (화면 900 의 70%) 에 맞춘다
        #expect(rect.size == CGSize(width: 157, height: 630))
    }

    @Test func bothLimitsApply() throws {
        // 1400x1000: 가로 비율 0.72, 세로 비율 0.63 → 세로가 더 빡빡하다
        let rect = try #require(frame(1400, 1000))
        #expect(rect.width <= 1008)
        #expect(rect.height <= 630)
        #expect(rect.height == 630)
        #expect(rect.width == 882)
    }

    @Test func exactlyAtLimitIsKept() throws {
        let rect = try #require(frame(1008, 630))
        #expect(rect.size == CGSize(width: 1008, height: 630))
    }

    @Test func neverUpscales() throws {
        let rect = try #require(frame(10, 10))
        #expect(rect.size == CGSize(width: 10, height: 10))
    }

    @Test func centerNearEdgeStaysOnScreen() throws {
        let rect = try #require(frame(400, 300, at: CGPoint(x: 10, y: 890)))
        #expect(rect.minX == 0)
        #expect(rect.maxY == 900)
        #expect(screen.contains(rect))
    }

    @Test func respectsOffsetScreens() throws {
        // 왼쪽에 붙은 보조 화면 (음수 좌표)
        let secondary = CGRect(x: -1920, y: 100, width: 1920, height: 1080)
        let rect = try #require(ImageZoomLayout.frame(
            pixelSize: CGSize(width: 6000, height: 6000), scale: 2,
            visibleFrame: secondary, center: CGPoint(x: secondary.midX, y: secondary.midY)
        ))
        #expect(secondary.contains(rect))
        // 한도 1344x756 중 세로가 먼저 걸린다
        #expect(rect.size == CGSize(width: 756, height: 756))
    }

    @Test func invalidInputsGiveNil() {
        #expect(ImageZoomLayout.frame(pixelSize: .zero, scale: 2, visibleFrame: screen, center: center) == nil)
        #expect(ImageZoomLayout.frame(pixelSize: CGSize(width: 10, height: 10), scale: 0, visibleFrame: screen, center: center) == nil)
        #expect(ImageZoomLayout.frame(pixelSize: CGSize(width: 10, height: 10), scale: 1, visibleFrame: .zero, center: center) == nil)
    }
}
