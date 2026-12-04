import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct LogViewModelTests {
    @Test
    func loadPopulatesSessionsSortedNewestFirst() async {
        let sessionRepo = MockSessionRepository()

        var oldest = SessionSnapshot()
        oldest.id = UUID()
        oldest.workoutName = "Oldest"
        oldest.date = Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 10))!

        var newest = SessionSnapshot()
        newest.id = UUID()
        newest.workoutName = "Newest"
        newest.date = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 1))!

        var middle = SessionSnapshot()
        middle.id = UUID()
        middle.workoutName = "Middle"
        middle.date = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 15))!

        sessionRepo.stubbedSessions = [oldest, middle, newest]

        let viewModel = LogViewModel(sessions: sessionRepo)
        await viewModel.load()

        let names = viewModel.sessions.map(\.workoutName)
        #expect(names == ["Newest", "Middle", "Oldest"])
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.isLoading == false)
    }

    @Test
    func loadSetsErrorMessageWhenRepositoryFails() async {
        let sessionRepo = MockSessionRepository()
        sessionRepo.shouldThrow = true

        let viewModel = LogViewModel(sessions: sessionRepo)
        await viewModel.load()

        #expect(viewModel.sessions.isEmpty)
        #expect(viewModel.errorMessage == "Could not load training history.")
        #expect(viewModel.isLoading == false)
    }

    @Test
    func monthSectionsGroupsByMonth() async {
        let sessionRepo = MockSessionRepository()

        var maySession = SessionSnapshot()
        maySession.id = UUID()
        maySession.workoutName = "May Workout"
        maySession.date = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 1))!

        var aprilSession = SessionSnapshot()
        aprilSession.id = UUID()
        aprilSession.workoutName = "April Workout"
        aprilSession.date = Calendar.current.date(from: DateComponents(year: 2026, month: 4, day: 25))!

        var alsoApril = SessionSnapshot()
        alsoApril.id = UUID()
        alsoApril.workoutName = "Also April"
        alsoApril.date = Calendar.current.date(from: DateComponents(year: 2026, month: 4, day: 20))!

        sessionRepo.stubbedSessions = [maySession, aprilSession, alsoApril]

        let viewModel = LogViewModel(sessions: sessionRepo)
        await viewModel.load()

        let sections = viewModel.monthSections
        #expect(sections.count == 2)

        let currentYear = Calendar.current.component(.year, from: Date())
        let currentMay = Calendar.current.standaloneMonthSymbols[4]
        let currentApril = Calendar.current.standaloneMonthSymbols[3]

        if currentYear == 2026 {
            #expect(sections[0].label == currentMay)
            #expect(sections[1].label == currentApril)
        }

        #expect(sections[0].sessions.count == 1)
        #expect(sections[0].sessions.first?.workoutName == "May Workout")
        #expect(sections[1].sessions.count == 2)
        #expect(sections[1].sessions.map(\.workoutName) == ["April Workout", "Also April"])
    }

    @Test
    func emptySessionsReturnsEmptySections() async {
        let sessionRepo = MockSessionRepository()
        sessionRepo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: sessionRepo)
        await viewModel.load()

        #expect(viewModel.sessions.isEmpty)
        #expect(viewModel.monthSections.isEmpty)
        #expect(viewModel.errorMessage == nil)
    }

    @Test
    func durationTextFormatsMinutesAndSeconds() async {
        let sessionRepo = MockSessionRepository()

        var session = SessionSnapshot()
        session.id = UUID()
        session.workoutName = "Test"
        session.durationSeconds = 1450
        session.date = Date()

        sessionRepo.stubbedSessions = [session]

        let viewModel = LogViewModel(sessions: sessionRepo)
        await viewModel.load()

        #expect(viewModel.durationText(for: session) == "24:10")
    }

    @Test
    func pastYearMonthLabelIncludesYear() async {
        let sessionRepo = MockSessionRepository()

        var pastSession = SessionSnapshot()
        pastSession.id = UUID()
        pastSession.workoutName = "Past"
        pastSession.date = Calendar.current.date(from: DateComponents(year: 2024, month: 12, day: 15))!

        sessionRepo.stubbedSessions = [pastSession]

        let viewModel = LogViewModel(sessions: sessionRepo)
        await viewModel.load()

        let sections = viewModel.monthSections
        #expect(sections.count == 1)
        #expect(sections[0].label == "\(Calendar.current.standaloneMonthSymbols[11]) 2024")
    }

    @Test(arguments: [
        ("en_US", "October"),
        ("uk_UA", "жовтень"),
        ("pl_PL", "październik"),
        ("de_DE", "Oktober"),
        ("fr_FR", "octobre")
    ])
    func monthHeadersUseStandaloneNames(localeID: String, expectedMonth: String) async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: localeID)
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 31)))
        let pastDate = try #require(calendar.date(from: DateComponents(year: 2025, month: 10, day: 15)))
        var current = SessionSnapshot()
        current.date = today
        var past = SessionSnapshot()
        past.date = pastDate
        let repository = MockSessionRepository()
        repository.stubbedSessions = [past, current]
        let viewModel = LogViewModel(sessions: repository, now: { today }, calendar: calendar)

        await viewModel.load()

        #expect(viewModel.monthSections.map(\.label) == [expectedMonth, "\(expectedMonth) 2025"])
    }

    @Test func changingAppLanguageUpdatesExistingMonthHeaders() throws {
        let calendar = Calendar(identifier: .gregorian)
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 15)))
        let preferences = WorkoutPreferences(appLanguage: .english)
        let model = LogViewModel(sessions: MockSessionRepository(), now: { date }, calendar: calendar,
                                 locale: { preferences.appLanguage.resolvedLocale })
        model.sessions = [SessionSnapshot(date: date)]
        #expect(model.monthSections.first?.label == "October")
        preferences.appLanguage = .ukrainian
        #expect(model.monthSections.first?.label == "жовтень")
    }

    @Test
    func loadGuardsAgainstConcurrentCalls() async {
        let sessionRepo = MockSessionRepository()
        var session = SessionSnapshot()
        session.workoutName = "Test"
        session.date = Date()
        sessionRepo.stubbedSessions = [session]

        let viewModel = LogViewModel(sessions: sessionRepo)

        // Gun off two concurrent loads
        async let _ = viewModel.load()
        async let _ = viewModel.load()

        // Wait for both to potentially finish
        try? await Task.sleep(for: .milliseconds(100))

        #expect(viewModel.sessions.count == 1)
    }
}
