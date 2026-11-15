import SwiftUI

/// A circular arrow for regenerating a workout with the same selection conditions.
struct RefreshIcon: View {
    var color: Color = Theme.text
    var size: CGFloat = Theme.typeCard

    var body: some View {
        Canvas { context, canvasSize in
            let scale = canvasSize.width / AppIcons.viewport
            context.scaleBy(x: scale, y: scale)
            var path = Path()
            path.move(to: CGPoint(x: 20, y: 9))
            path.addCurve(to: CGPoint(x: 12, y: 4), control1: CGPoint(x: 18.8, y: 5.9), control2: CGPoint(x: 15.7, y: 4))
            path.addCurve(to: CGPoint(x: 4, y: 12), control1: CGPoint(x: 7.6, y: 4), control2: CGPoint(x: 4, y: 7.6))
            path.addCurve(to: CGPoint(x: 12, y: 20), control1: CGPoint(x: 4, y: 16.4), control2: CGPoint(x: 7.6, y: 20))
            path.addCurve(to: CGPoint(x: 19.4, y: 15), control1: CGPoint(x: 15.4, y: 20), control2: CGPoint(x: 18.3, y: 18))
            path.move(to: CGPoint(x: 20, y: 4))
            path.addLine(to: CGPoint(x: 20, y: 9))
            path.addLine(to: CGPoint(x: 15, y: 9))
            context.stroke(path, with: .color(color), style: AppIcons.stroke)
        }
        .frame(width: size, height: size)
    }
}
