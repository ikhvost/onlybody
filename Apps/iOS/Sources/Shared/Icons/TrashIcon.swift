import SwiftUI

struct TrashIcon: View {
    var color: Color = Theme.text
    var size: CGFloat = Theme.type20

    var body: some View {
        Canvas { context, canvasSize in
            let scale = canvasSize.width / AppIcons.viewport
            context.scaleBy(x: scale, y: scale)
            var path = Path()
            path.move(to: CGPoint(x: 4, y: 6))
            path.addLine(to: CGPoint(x: 20, y: 6))
            path.move(to: CGPoint(x: 9, y: 6))
            path.addLine(to: CGPoint(x: 9, y: 3))
            path.addLine(to: CGPoint(x: 15, y: 3))
            path.addLine(to: CGPoint(x: 15, y: 6))
            path.move(to: CGPoint(x: 6, y: 6))
            path.addLine(to: CGPoint(x: 7, y: 20))
            path.addLine(to: CGPoint(x: 17, y: 20))
            path.addLine(to: CGPoint(x: 18, y: 6))
            path.move(to: CGPoint(x: 10, y: 10))
            path.addLine(to: CGPoint(x: 10, y: 16))
            path.move(to: CGPoint(x: 14, y: 10))
            path.addLine(to: CGPoint(x: 14, y: 16))
            context.stroke(path, with: .color(color), style: AppIcons.stroke)
        }
        .frame(width: size, height: size)
    }
}
