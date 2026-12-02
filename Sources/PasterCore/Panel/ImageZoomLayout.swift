import CoreGraphics

/// 이미지 확대 창의 위치 · 크기.
public enum ImageZoomLayout {
    /// 화면의 보이는 영역 대비 최대 크기 (가로 · 세로 각각 70%)
    public static let defaultMaxFraction: CGFloat = 0.7

    /// 원본 크기(px ÷ 화면 배율 = pt)로 보이되, 가로나 세로가 화면 보이는 영역의 `maxFraction` 을 넘으면
    /// 비율을 지켜 둘 다 들어가게 줄인다. 키우지는 않는다.
    /// `center` 에 가운데를 맞추고, 화면 밖으로 나가는 만큼 안으로 밀어 넣는다.
    /// 크기를 알 수 없거나 화면이 비어 있으면 nil.
    public static func frame(
        pixelSize: CGSize,
        scale: CGFloat,
        visibleFrame: CGRect,
        center: CGPoint,
        maxFraction: CGFloat = defaultMaxFraction
    ) -> CGRect? {
        guard pixelSize.width > 0, pixelSize.height > 0, scale > 0, maxFraction > 0 else { return nil }
        guard visibleFrame.width > 0, visibleFrame.height > 0 else { return nil }

        let natural = CGSize(width: pixelSize.width / scale, height: pixelSize.height / scale)
        let maxSize = CGSize(
            width: floorPoints(visibleFrame.width * maxFraction),
            height: floorPoints(visibleFrame.height * maxFraction)
        )
        let ratio = min(1, maxSize.width / natural.width, maxSize.height / natural.height)
        // 한도를 넘지 않게 내림하고, 1pt 미만으로 줄어 사라지지 않게 한다
        let size = CGSize(
            width: min(max(floorPoints(natural.width * ratio), 1), maxSize.width),
            height: min(max(floorPoints(natural.height * ratio), 1), maxSize.height)
        )
        let x = min(max(center.x - size.width / 2, visibleFrame.minX), visibleFrame.maxX - size.width)
        let y = min(max(center.y - size.height / 2, visibleFrame.minY), visibleFrame.maxY - size.height)
        return CGRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
    }

    /// 1440 × 0.7 = 1007.999… 처럼 부동소수점 오차로 1pt 가 깎이지 않게 아주 작은 여유를 두고 내림한다.
    private static func floorPoints(_ value: CGFloat) -> CGFloat {
        (value + 1e-6).rounded(.down)
    }
}
