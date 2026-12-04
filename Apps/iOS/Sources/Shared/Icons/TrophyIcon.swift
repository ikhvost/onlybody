import SwiftUI

struct TrophyIcon: View {
    var color: Color = Theme.accent
    var size: CGFloat = Theme.type20

    var body: some View {
        Canvas { context, canvasSize in
            let scale = canvasSize.width / AppIcons.viewport
            context.scaleBy(x: scale, y: scale)

            var path = Path()
            path.move(to: CGPoint(x: 8, y: 4))
            path.addLine(to: CGPoint(x: 16, y: 4))
            path.addLine(to: CGPoint(x: 16, y: 10))
            path.addCurve(to: CGPoint(x: 8, y: 10), control1: CGPoint(x: 16, y: 14), control2: CGPoint(x: 8, y: 14))
            path.closeSubpath()

            path.move(to: CGPoint(x: 8, y: 6))
            path.addLine(to: CGPoint(x: 5, y: 6))
            path.addLine(to: CGPoint(x: 5, y: 9))
            path.addCurve(to: CGPoint(x: 8, y: 11), control1: CGPoint(x: 5, y: 10.5), control2: CGPoint(x: 6.5, y: 11))

            path.move(to: CGPoint(x: 16, y: 6))
            path.addLine(to: CGPoint(x: 19, y: 6))
            path.addLine(to: CGPoint(x: 19, y: 9))
            path.addCurve(to: CGPoint(x: 16, y: 11), control1: CGPoint(x: 19, y: 10.5), control2: CGPoint(x: 17.5, y: 11))

            path.move(to: CGPoint(x: 12, y: 13))
            path.addLine(to: CGPoint(x: 12, y: 19))
            path.move(to: CGPoint(x: 8, y: 19))
            path.addLine(to: CGPoint(x: 16, y: 19))

            context.stroke(path, with: .color(color), style: AppIcons.stroke)
        }
        .frame(width: size, height: size)
    }
}
