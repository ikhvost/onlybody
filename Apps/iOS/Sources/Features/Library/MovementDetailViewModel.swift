import Foundation
import Observation

@MainActor
@Observable
final class MovementDetailViewModel {
    private let locale: @MainActor () -> Locale
    private let timeSource: any WorkoutTimeSource
    private let allowsVideoLoading: Bool
    private let usesLocalPlayer: Bool
    private let network: any NetworkAvailabilitySource
    private var hasNetwork = true
    var playerSessionID: UUID? { preparedSessionID }

    let demonstration: ExerciseDemonstration?
    /// Localized offline technique cues for the exercise; empty for custom movements.
    let techniqueTips: [LocalizedStringResource]
    /// Shareable Universal Link for catalog exercises; `nil` for custom movements.
    let shareURL: URL?
    let playerDocument: YouTubeEmbedDocument?
    private(set) var demonstrationState: DemonstrationPlaybackState = .idle
    private var preparedSessionID: UUID?
    private(set) var playerTimeoutID: UUID?
    private(set) var playerPauseRevision = 0
    private(set) var isPlayerActive = true

    var exercise: ExerciseSnapshot

    var muscleDiagram: MuscleDiagram {
        MuscleDiagram(
            primaryMuscles: exercise.primaryMuscles,
            secondaryMuscles: exercise.supportingMuscles,
            isFullBody: exercise.muscleProfile.isFullBody)
    }

    var muscleDiagramDescription: String {
        let locale = locale()
        let diagram = muscleDiagram
        var descriptions = [locale.string(.uiMuscleGroupsFrontAndBackViews)]
        if diagram.isFullBody { descriptions.append(locale.string(.uiFullBodyExercisePrimaryAndSecondaryGroupsAreHighlighted)) }
        if !diagram.primary.isEmpty {
            let groups = diagram.primary.map { CatalogLocalization.label($0.rawValue, locale: locale) }.joined(separator: ", ")
            descriptions.append(locale.string(.uiPrimaryGroups(groups)))
        }
        if !diagram.secondary.isEmpty {
            let groups = diagram.secondary.map { CatalogLocalization.label($0.rawValue, locale: locale) }.joined(separator: ", ")
            descriptions.append(locale.string(.uiSecondaryGroups(groups)))
        }
        if !diagram.hasHighlightedRegions { descriptions.append(locale.string(.uiNoMuscleGroupsSpecifiedMessage08A1)) }
        return descriptions.joined(separator: " ")
    }

    init(
        exercise: ExerciseSnapshot,
        demonstration: ExerciseDemonstration? = nil,
        techniqueTips: [LocalizedStringResource] = [],
        shareURL: URL? = nil,
        bundleIdentifier: String = Bundle.main.bundleIdentifier ?? "",
        allowsVideoLoading: Bool = true,
        localPlayerDocument: YouTubeEmbedDocument? = nil,
        network: any NetworkAvailabilitySource = SystemNetworkAvailabilitySource(),
        timeSource: any WorkoutTimeSource = SystemWorkoutTimeSource(),
        locale: @escaping @MainActor () -> Locale = { .autoupdatingCurrent }
    ) {
        self.locale = locale
        self.exercise = exercise
        self.demonstration = demonstration
        self.techniqueTips = techniqueTips
        self.shareURL = shareURL
        usesLocalPlayer = localPlayerDocument != nil
        playerDocument = localPlayerDocument ?? demonstration.flatMap {
            YouTubeEmbedDocument(demonstration: $0, bundleIdentifier: bundleIdentifier)
        }
        self.allowsVideoLoading = allowsVideoLoading
        self.network = network
        self.timeSource = timeSource
    }

    func loadDemonstration() {
        guard isPlayerActive, let demonstration else { return }
        guard hasNetwork else {
            demonstrationState = .offline
            return
        }
        guard allowsVideoLoading else {
            if usesLocalPlayer { preparedSessionID = UUID() }
            demonstrationState = .ready
            return
        }
        guard demonstration.isValid, playerDocument != nil else {
            demonstrationState = .failed(.configuration)
            return
        }
        preparedSessionID = UUID()
        playerTimeoutID = UUID()
        demonstrationState = .loading
    }

    /// Preparing the player never starts playback; the embedded Play button does that.
    func prepareDemonstration() {
        guard demonstrationState == .idle else { return }
        loadDemonstration()
    }

    func monitorDemonstrationConnection() async {
        guard allowsVideoLoading, demonstration != nil else { return }
        for await available in network.updates() {
            guard !Task.isCancelled else { return }
            let wasAvailable = hasNetwork
            hasNetwork = available
            if !available {
                preparedSessionID = nil
                playerTimeoutID = nil
                demonstrationState = .offline
            } else if !wasAvailable {
                demonstrationState = .idle
                prepareDemonstration()
            }
        }
    }

    func receivePlayerEvent(_ event: DemonstrationPlayerEvent, sessionID: UUID) {
        guard sessionID == playerSessionID else { return }
        if case .failed(let failure) = event {
            failDemonstration(failure)
            return
        }
        guard isPlayerActive else { return }
        switch event {
        case .ready, .ended: demonstrationState = .ready
        case .playing: demonstrationState = .playing
        case .paused: demonstrationState = .paused
        case .buffering:
            demonstrationState = .loading
            if playerTimeoutID == nil { playerTimeoutID = UUID() }
            return
        case .failed: return
        }
        playerTimeoutID = nil
    }

    /// Called by a cancellable view task; tests advance an injected clock.
    func waitForPlayerTimeout(_ timeoutID: UUID) async {
        do {
            try await timeSource.sleep(for: .seconds(20))
            guard !Task.isCancelled, playerTimeoutID == timeoutID, demonstrationState == .loading else { return }
            failDemonstration(.connection)
        } catch {
            // Leaving the screen or receiving a player event cancels the deadline.
        }
    }

    func setPlayerActive(_ active: Bool) {
        isPlayerActive = active
        guard !active else {
            prepareDemonstration()
            return
        }
        playerPauseRevision += 1
        playerTimeoutID = nil
        if demonstrationState == .loading {
            closeDemonstration()
            return
        }
        if playerSessionID != nil { demonstrationState = .paused }
    }

    func closeDemonstration() {
        preparedSessionID = nil
        playerTimeoutID = nil
        demonstrationState = .idle
    }

    private func failDemonstration(_ failure: DemonstrationFailure) {
        preparedSessionID = nil
        playerTimeoutID = nil
        demonstrationState = .failed(failure)
    }

}
