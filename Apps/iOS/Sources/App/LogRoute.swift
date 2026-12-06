import Foundation

/// Navigation destinations inside the Log tab.
enum LogRoute: Hashable {
    case session(UUID)
    case exerciseHistory(String)
}
