import SwiftUI

struct SkeletonOverlayView: View {
    let landmarks: [BodyLandmarkPoint]
    let connections: [SkeletonConnection]
    let status: PostureStatus

    private var highlightColor: Color {
        switch status {
        case .aligned: return .green
        case .adjust: return .orange
        case .caution: return .red
        case .searching: return .cyan
        }
    }

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                for seg in connections {
                    let start = CGPoint(x: seg.from.x * size.width, y: seg.from.y * size.height)
                    let end = CGPoint(x: seg.to.x * size.width, y: seg.to.y * size.height)
                    var path = Path()
                    path.move(to: start)
                    path.addLine(to: end)
                    let color: Color = seg.isSpineSegment ? highlightColor : .white.opacity(0.85)
                    context.stroke(
                        path,
                        with: .color(color),
                        style: StrokeStyle(lineWidth: seg.isSpineSegment ? 5.5 : 3.0, lineCap: .round)
                    )
                }

                for point in landmarks {
                    let center = CGPoint(x: point.location.x * size.width, y: point.location.y * size.height)
                    let dotRect = CGRect(x: center.x - 5.5, y: center.y - 5.5, width: 11, height: 11)
                    context.fill(Path(ellipseIn: dotRect), with: .color(highlightColor))
                    context.stroke(Path(ellipseIn: dotRect), with: .color(.white), lineWidth: 1.5)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
