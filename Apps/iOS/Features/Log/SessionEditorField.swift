import Foundation

/// Focus target inside the saved-session editor.
enum SessionEditorField: Hashable {
    case minutes
    case seconds
    case reps(UUID)
    case weight(UUID)
}
