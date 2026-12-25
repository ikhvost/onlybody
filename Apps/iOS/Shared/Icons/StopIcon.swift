import SwiftUI

struct StopIcon: View {
    var color: Color = Theme.text
    var size: CGFloat = Theme.type20

    var body: some View {
        Canvas { context, canvasSize in
            let scale = canvasSize.width / AppIcons.viewport
            context.scaleBy(x: scale, y: scale)
            let rect = CGRect(x: 6, y: 6, width: 12, height: 12)
            let path = RoundedRectangle(cornerRadius: 2).path(in: rect)
            context.fill(path, with: .color(color))
        }
        .frame(width: size, height: size)
        .accessibilityElement()
    }
}
