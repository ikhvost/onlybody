/// System boundary for presenting the native App Store review sheet.
@MainActor
protocol AppReviewClient {
    /// Requests a review in the active scene and returns whether a presentation attempt was made.
    @discardableResult
    func requestReview() -> Bool
}
