import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct YouTubeIntegrationTests {
    @Test func hostedAppUsesItsOwnIdentityForYouTube() throws {
        #if ONLYWEIGHTS
        let expectedIdentity = "ikhvost.onlyweights"
        #else
        let expectedIdentity = "ikhvost.onlybody"
        #endif
        let identity = try #require(Bundle.main.bundleIdentifier)
        #expect(identity == expectedIdentity)
        let demonstration = ExerciseDemonstration(
            id: "test", exerciseName: "Test", videoID: "Yw9RPfBRjx0", author: "Test author", startSeconds: 0
        )
        let document = try #require(YouTubeEmbedDocument(demonstration: demonstration, bundleIdentifier: identity))
        #expect(document.baseURL.absoluteString == "https://\(expectedIdentity)")
        #expect(document.html.contains("\"origin\":\"https:\\/\\/\(expectedIdentity)\""))
        #expect(document.html.contains("strict-origin-when-cross-origin"))
        #expect(document.html.contains("https://www.youtube.com/iframe_api"))
        #expect(document.html.contains("\"controls\":1"))
        #expect(document.html.contains("https:\\/\\/www.youtube-nocookie.com"))
        #expect(document.html.contains("\"autoplay\":0"))
    }

    @Test func openingAGuidePreparesPlaybackWithoutPermissionOrAutoplay() throws {
        let demonstration = ExerciseDemonstration(
            id: "test", exerciseName: "Test", videoID: "Yw9RPfBRjx0", author: "Test author", startSeconds: 0
        )
        let model = MovementDetailViewModel(
            exercise: ExerciseSnapshot(name: "Test"), demonstration: demonstration,
            bundleIdentifier: try #require(Bundle.main.bundleIdentifier), network: ManualNetworkAvailabilitySource()
        )
        model.prepareDemonstration()
        let session = try #require(model.playerSessionID)
        #expect(model.demonstrationState == .loading)
        model.receivePlayerEvent(.ready, sessionID: session)
        #expect(model.demonstrationState == .ready)
        #expect(Bundle.main.object(forInfoDictionaryKey: "NSUserTrackingUsageDescription") == nil)
        model.setPlayerActive(false)
        #expect(model.demonstrationState == .paused)
        model.closeDemonstration()
        #expect(model.playerSessionID == nil)
    }

    @Test func playerMeetsMinimumViewportDimensions() {
        #expect(Theme.demonstrationMinimumWidth >= 200)
        #expect(Theme.demonstrationHeight >= 200)
    }

    @Test func unavailableAndUnidentifiedPlayersFailRecoverably() {
        for code in [100, 101, 150] {
            #expect(DemonstrationFailure(playerError: code) == .unavailable)
        }
        #expect(DemonstrationFailure(playerError: 153) == .configuration)
    }

    @Test func privacyManifestDeclaresNonTrackingNonLinkedYouTubeData() throws {
        let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let data = try Data(contentsOf: url)
        let manifest = try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(manifest["NSPrivacyTracking"] as? Bool == false)
        let trackingDomains = try #require(manifest["NSPrivacyTrackingDomains"] as? [String])
        #expect(trackingDomains.isEmpty)

        let accessedAPIs = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        #expect(accessedAPIs.contains { entry in
            entry["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults"
                && (entry["NSPrivacyAccessedAPITypeReasons"] as? [String])?.contains("CA92.1") == true
        })

        let expectedPurposes: [String: [String]] = [
            "NSPrivacyCollectedDataTypeCoarseLocation": [
                "NSPrivacyCollectedDataTypePurposeAppFunctionality",
                "NSPrivacyCollectedDataTypePurposeAnalytics"
            ],
            "NSPrivacyCollectedDataTypeProductInteraction": [
                "NSPrivacyCollectedDataTypePurposeAppFunctionality",
                "NSPrivacyCollectedDataTypePurposeAnalytics"
            ],
            "NSPrivacyCollectedDataTypeOtherDiagnosticData": [
                "NSPrivacyCollectedDataTypePurposeAppFunctionality",
                "NSPrivacyCollectedDataTypePurposeAnalytics"
            ],
            "NSPrivacyCollectedDataTypeAdvertisingData": [
                "NSPrivacyCollectedDataTypePurposeAppFunctionality",
                "NSPrivacyCollectedDataTypePurposeThirdPartyAdvertising"
            ],
            "NSPrivacyCollectedDataTypeDeviceID": [
                "NSPrivacyCollectedDataTypePurposeAppFunctionality",
                "NSPrivacyCollectedDataTypePurposeThirdPartyAdvertising"
            ]
        ]

        let collected = try #require(manifest["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
        #expect(collected.count == expectedPurposes.count)
        var observedPurposes: [String: [String]] = [:]
        for entry in collected {
            let dataType = try #require(entry["NSPrivacyCollectedDataType"] as? String)
            #expect(entry["NSPrivacyCollectedDataTypeLinked"] as? Bool == false)
            #expect(entry["NSPrivacyCollectedDataTypeTracking"] as? Bool == false)
            let purposes = try #require(entry["NSPrivacyCollectedDataTypePurposes"] as? [String])
            observedPurposes[dataType] = purposes
        }
        #expect(observedPurposes == expectedPurposes)
    }
}
