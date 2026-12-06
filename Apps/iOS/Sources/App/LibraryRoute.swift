import Foundation

/// Navigation destinations inside the Library tab.
enum LibraryRoute: Hashable {
    case movement(UUID)
    case exerciseHistory(String)
}
