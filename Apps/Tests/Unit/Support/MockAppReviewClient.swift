import Foundation
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
final class MockAppReviewClient: AppReviewClient {
    var shouldSucceed = true
    private(set) var requestCount = 0

    func requestReview() -> Bool {
        requestCount += 1
        return shouldSucceed
    }
}
