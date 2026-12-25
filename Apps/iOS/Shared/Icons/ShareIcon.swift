import SwiftUI

struct ShareIcon: View {
    var color: Color = Theme.text
    var size: CGFloat = Theme.type20

    var body: some View {
        Canvas { context, canvasSize in
            let scale = canvasSize.width / AppIcons.viewport
            context.scaleBy(x: scale, y: scale)

            var arrow = Path()
            arrow.move(to: CGPoint(x: 12, y: 15))
            arrow.addLine(to: CGPoint(x: 12, y: 4))
            arrow.move(to: CGPoint(x: 8, y: 8))
            arrow.addLine(to: CGPoint(x: 12, y: 4))
            arrow.addLine(to: CGPoint(x: 16, y: 8))
            context.stroke(arrow, with: .color(color), style: AppIcons.stroke)

            var tray = Path()
            tray.move(to: CGPoint(x: 8, y: 11))
            tray.addLine(to: CGPoint(x: 5, y: 11))
            tray.addLine(to: CGPoint(x: 5, y: 20))
            tray.addLine(to: CGPoint(x: 19, y: 20))
            tray.addLine(to: CGPoint(x: 19, y: 11))
            tray.addLine(to: CGPoint(x: 16, y: 11))
            context.stroke(tray, with: .color(color), style: AppIcons.stroke)
        }
        .frame(width: size, height: size)
    }
}
