import Foundation
import Observation

@MainActor
@Observable
final class LogViewModel {
    private let locale: @MainActor () -> Locale
    private let sessionsRepository: any SessionRepository
    private let preferences: WorkoutPreferences
    private let muscleProfiles: [String: ExerciseMuscleProfile]

    let weeklyGoalOptions = Array(StreakCalculator.weeklyGoalRange)

    var weeklyStreakGoal: Int {
        get { preferences.weeklyStreakGoal }
        set { preferences.weeklyStreakGoal = newValue }
    }

    var stats: StreakStats {
        StreakCalculator().calculate(
            sessions: sessions,
            weeklyGoal: preferences.weeklyStreakGoal,
            today: now(),
            calendar: calendar
        )
    }

    var heatmap: [[Bool]] = Array(repeating: Array(repeating: false, count: 20), count: 7)
    var selectedMuscleMode: LogMuscleDisplayMode = .volumeWeek
    var selectedMusclePeriod: MuscleVolumePeriod = .week
    var selectedMuscle: MuscleGroup?
    var muscleVolume = MuscleVolumeSummary.empty(period: .week)
    var muscleFreshness: MuscleFreshnessSummary = .empty

    var activeDaysInHeatmap: Int { heatmap.flatMap { $0 }.filter { $0 }.count }

    var sessions: [SessionSnapshot] = []
    var isLoading = false
    private var loadFailed = false
    var errorMessage: String? { loadFailed ? locale().string(.uiCouldNotLoadTrainingHistory) : nil }

    var monthSections: [(label: String, sessions: [SessionSnapshot])] {
        let grouped = Dictionary(grouping: sessions) { session in
            monthKey(for: session.date)
        }
        let sortedKeys = grouped.keys.sorted(by: >)
        return sortedKeys.map { key in
            let label = monthLabel(for: key)
            let sortedSessions = grouped[key]?.sorted { $0.date > $1.date } ?? []
            return (label, sortedSessions)
        }
    }

    init(
        sessions: any SessionRepository,
        preferences: WorkoutPreferences = WorkoutPreferences(),
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        locale: (@MainActor () -> Locale)? = nil,
        muscleProfiles: [String: ExerciseMuscleProfile] = ExerciseMuscleCatalog.profiles
    ) {
        self.locale = locale ?? { calendar.locale ?? .autoupdatingCurrent }
        self.preferences = preferences
        self.now = now
        self.calendar = calendar
        self.sessionsRepository = sessions
        self.muscleProfiles = muscleProfiles
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        loadFailed = false
        defer { isLoading = false }

        do {
            sessions = try await sessionsRepository.allSessions()
                .sorted { $0.date > $1.date }
            heatmap = buildHeatmap(sessions: sessions)
            refreshMuscleSummaries()
        } catch {
            loadFailed = true
        }
    }

    func selectMuscleMode(_ mode: LogMuscleDisplayMode) {
        selectedMuscleMode = mode
        selectedMuscle = nil
        if let period = mode.volumePeriod {
            selectedMusclePeriod = period
        }
        refreshMuscleSummaries()
    }

    func selectMusclePeriod(_ period: MuscleVolumePeriod) {
        switch period {
        case .week: selectMuscleMode(.volumeWeek)
        case .month: selectMuscleMode(.volumeMonth)
        }
    }

    func toggleSelectedMuscle(_ muscle: MuscleGroup) {
        selectedMuscle = (selectedMuscle == muscle) ? nil : muscle
    }

    func dayText(for session: SessionSnapshot) -> String {
        session.date.formatted(.dateTime.day().locale(locale()))
    }

    func weekdayText(for session: SessionSnapshot) -> String {
        session.date.formatted(.dateTime.weekday(.wide).locale(locale()))
    }

    func durationText(for session: SessionSnapshot) -> String {
        Duration.seconds(session.durationSeconds)
            .formatted(.time(pattern: .minuteSecond))
    }

    private let calendar: Calendar
    private let now: () -> Date

    private func refreshMuscleSummaries() {
        muscleVolume = MuscleVolumeCalculator(profiles: muscleProfiles).calculate(
            sessions: sessions,
            period: selectedMusclePeriod,
            today: now(),
            calendar: calendar
        )
        muscleFreshness = MuscleFreshnessCalculator(profiles: muscleProfiles).calculate(
            sessions: sessions,
            now: now()
        )
        guard let selected = selectedMuscle else { return }
        switch selectedMuscleMode {
        case .volumeWeek, .volumeMonth:
            if muscleVolume.entry(for: selected) == nil {
                selectedMuscle = nil
            }
        case .freshness:
            if muscleFreshness.status(for: selected) == .untrained {
                selectedMuscle = nil
            }
        }
    }

    private func monthKey(for date: Date) -> String {
        let components = calendar.dateComponents([.year, .month], from: date)
        guard let year = components.year, let month = components.month else {
            return "0000-00"
        }
        return "\(year)-\(month.formatted(.number.precision(.integerLength(2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX"))))"
    }

    private func monthLabel(for key: String) -> String {
        let parts = key.split(separator: "-")
        guard parts.count == 2,
              let year = Int(parts[0]),
              let month = Int(parts[1]) else { return key }

        var displayCalendar = calendar
        displayCalendar.locale = locale()
        let monthName = displayCalendar.standaloneMonthSymbols[month - 1]
        let currentYear = calendar.component(.year, from: now())

        if year == currentYear {
            return monthName
        }
        return "\(monthName) \(year)"
    }

    private func buildHeatmap(sessions: [SessionSnapshot]) -> [[Bool]] {
        ActivityHeatmapCalculator().calculate(sessions: sessions, weeks: 20, today: now(), calendar: calendar).grid
    }
}
