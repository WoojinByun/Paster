import AppKit
import ImageIO
import PasterCore

/// 미리보기 이미지 위에 마우스를 올렸을 때 띄우는 확대 창.
/// 원본 크기(pt)로, 패널이 있는 화면의 가로 · 세로 설정 비율(기본 70%)을 넘으면 그 안에 맞게 줄여 패널 가운데에 띄운다.
@MainActor
final class ImageZoomController {
    private let settings: PasterSettings
    /// 크기 · 위치 기준이 되는 Paster 패널
    weak var anchorWindow: NSWindow?
    private var window: ImageZoomPanel?
    /// 지금 마우스가 올라가 있는 항목. 디코딩이 끝났을 때 아직 올라가 있는지 확인한다
    private var hoveredID: Int64?
    private var loadTask: Task<Void, Never>?
    /// 마지막으로 만든 확대 이미지. 같은 항목에 다시 올리면 디코딩하지 않는다
    private var last: (id: Int64, layout: Layout, image: CGImage, frame: CGRect)?

    private struct Layout: Equatable {
        var visibleFrame: CGRect
        var scale: CGFloat
        var center: CGPoint
        var maxFraction: CGFloat
    }

    init(settings: PasterSettings) {
        self.settings = settings
    }

    func show(id: Int64, url: URL, pixelSize: CGSize?) {
        guard hoveredID != id else { return }
        hoveredID = id
        loadTask?.cancel()
        guard let anchor = anchorWindow, let screen = anchor.screen ?? NSScreen.main else { return }
        let layout = Layout(
            visibleFrame: screen.visibleFrame,
            scale: screen.backingScaleFactor,
            center: CGPoint(x: anchor.frame.midX, y: anchor.frame.midY),
            // 설정에서 바꾼 최대 크기가 재시작 없이 다음 확대부터 적용되도록 띄울 때마다 읽는다
            maxFraction: CGFloat(settings.imageZoomPercent) / 100
        )
        if let last, last.id == id, last.layout == layout {
            present(last.image, frame: last.frame)
            return
        }
        loadTask = Task { [weak self] in
            // 큰 이미지 디코딩은 메인 밖에서. 화면에 보일 크기 × 배율까지만 디코딩한다
            let result = await Task.detached(priority: .userInitiated) { () -> (CGImage, CGRect)? in
                guard let pixels = pixelSize ?? Self.pixelSize(of: url),
                      let frame = ImageZoomLayout.frame(
                          pixelSize: pixels,
                          scale: layout.scale,
                          visibleFrame: layout.visibleFrame,
                          center: layout.center,
                          maxFraction: layout.maxFraction
                      )
                else { return nil }
                let maxPixelSize = Int((max(frame.width, frame.height) * layout.scale).rounded(.up))
                guard let image = ThumbnailCache.makeThumbnail(url: url, maxPixelSize: maxPixelSize) else { return nil }
                return (image, frame)
            }.value
            guard let self, !Task.isCancelled, self.hoveredID == id, let result else { return }
            self.last = (id, layout, result.0, result.1)
            self.present(result.0, frame: result.1)
        }
    }

    func hide() {
        hoveredID = nil
        loadTask?.cancel()
        loadTask = nil
        window?.orderOut(nil)
    }

    private func present(_ image: CGImage, frame: CGRect) {
        let window = window ?? ImageZoomPanel()
        self.window = window
        window.show(NSImage(cgImage: image, size: frame.size), frame: frame)
    }

    /// DB 에 크기가 없을 때만 파일 헤더에서 읽는다.
    nonisolated private static func pixelSize(of url: URL) -> CGSize? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return CGSize(width: width, height: height)
    }
}

/// 테두리 없는 확대 창. 키 창이 되지 않아 Paster 패널의 포커스를 빼앗지 않고,
/// 마우스 이벤트를 무시해 밑에 있는 미리보기의 마우스 추적이 계속 동작한다.
private final class ImageZoomPanel: NSPanel {
    private let imageView = NSImageView()

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        // Paster 패널(.floating) 보다 위
        level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        hasShadow = true
        animationBehavior = .none
        // 투명한 이미지도 알아보도록 창 배경을 깐다
        backgroundColor = .windowBackgroundColor
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.imageFrameStyle = .none
        contentView = imageView
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func show(_ image: NSImage, frame: CGRect) {
        imageView.image = image
        setFrame(frame, display: true)
        // 키 창으로 만들지 않고 앞으로만 가져온다
        orderFrontRegardless()
    }
}
