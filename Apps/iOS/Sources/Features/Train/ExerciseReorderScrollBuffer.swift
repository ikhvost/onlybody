import SwiftUI

@MainActor
final class ExerciseReorderScrollBuffer {
    var viewport = CGRect.zero
    var metrics = ExerciseReorderScrollMetrics(offset: 0, maximumOffset: 0)
}
