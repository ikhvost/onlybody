import SwiftUI

/// Scrolls only while a lifted card is held near the viewport's top or bottom edge.
struct ExerciseReorderAutoScroll: ViewModifier {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Binding var location: CGPoint?
    @State private var position = ScrollPosition()
    @State private var buffer = ExerciseReorderScrollBuffer()

    func body(content: Content) -> some View {
        if voiceOverEnabled {
            content
        } else {
            content
                .scrollPosition($position)
                .scrollDisabled(location != nil)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { buffer.viewport = $0 }
                .onScrollGeometryChange(for: ExerciseReorderScrollMetrics.self) { geometry in
                    ExerciseReorderScrollMetrics(
                        offset: geometry.contentOffset.y,
                        maximumOffset: max(0, geometry.contentSize.height - geometry.containerSize.height + geometry.contentInsets.bottom)
                    )
                } action: { _, value in buffer.metrics = value }
                .onChange(of: location == nil) { _, ended in
                    if ended { position = ScrollPosition() }
                }
                .task(id: location != nil) {
                    while location != nil, !Task.isCancelled {
                        do { try await Task.sleep(for: .milliseconds(16)) } catch { return }
                        guard let location, buffer.viewport.height > 0 else { continue }
                        let edge = Theme.exerciseReorderScrollEdge
                        let top = max(0, min(1, (buffer.viewport.minY + edge - location.y) / edge))
                        let bottom = max(0, min(1, (location.y - buffer.viewport.maxY + edge) / edge))
                        let distance = (bottom - top) * Theme.exerciseReorderScrollStep
                        guard distance != 0 else { continue }
                        let destination = min(buffer.metrics.maximumOffset, max(0, buffer.metrics.offset + distance))
                        if destination != buffer.metrics.offset { position.scrollTo(y: destination) }
                    }
                }
        }
    }
}
