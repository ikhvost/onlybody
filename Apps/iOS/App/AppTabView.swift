import SwiftUI

struct AppTabView: View {
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let composition: AppComposition
    @State private var selectedTab: AppTab = .train
    @State private var trainPath: [TrainRoute] = []
    @State private var logPath: [LogRoute] = []
    @State private var libraryPath: [LibraryRoute] = []
    @State private var historyRevision = 0
    @State private var deepLinkRouter: ExerciseDeepLinkRouter

    init(composition: AppComposition) {
        self.composition = composition
        _deepLinkRouter = State(initialValue: composition.exerciseDeepLinkRouter())
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab(locale.string(.uiDesignTrain), systemImage: "figure.strengthtraining.traditional", value: AppTab.train) {
                TrainRootView(
                    composition: composition,
                    path: $trainPath,
                    deepLinkRouter: deepLinkRouter,
                    onSessionSaved: { historyRevision += 1 },
                    onDataImported: {
                        logPath = []
                        historyRevision += 1
                    }
                )
                    .font(Theme.fontSans(Theme.typeBody))
                    .toolbar(trainPath.isEmpty ? .visible : .hidden, for: .tabBar)
            }
            .accessibilityIdentifier("tab.train")

            Tab(locale.string(.uiDesignLog), systemImage: "clock.arrow.circlepath", value: AppTab.log) {
                LogRootView(
                    viewModel: composition.log(),
                    path: $logPath,
                    revision: historyRevision,
                    makeDetail: composition.sessionDetail,
                    makeEditor: composition.sessionEditor,
                    makeMovement: composition.movement,
                    makeExerciseHistory: composition.exerciseHistory
                )
                    .font(Theme.fontSans(Theme.typeBody))
                    .toolbar(logPath.isEmpty ? .visible : .hidden, for: .tabBar)
            }
            .accessibilityIdentifier("tab.log")

            Tab(locale.string(.uiDesignExercises), systemImage: "books.vertical", value: AppTab.library) {
                LibraryRootView(composition: composition, path: $libraryPath, deepLinkRouter: deepLinkRouter)
                    .font(Theme.fontSans(Theme.typeBody))
                    .toolbar(libraryPath.isEmpty ? .visible : .hidden, for: .tabBar)
            }
            .accessibilityIdentifier("tab.library")
        }
        .tabBarMinimizeBehavior(.never)
        .tint(Theme.accent)
        .background(Theme.bg)
        .transaction { transaction in
            if reduceMotion { transaction.animation = nil; transaction.disablesAnimations = true }
        }
        .preferredColorScheme(.dark)
        .onOpenURL { url in
            Task { await deepLinkRouter.receive(url) }
        }
        .onChange(of: deepLinkRouter.libraryExercise) { _, exercise in
            if exercise != nil { selectedTab = .library }
        }
        .onChange(of: deepLinkRouter.needsLibraryFallback) { _, needsFallback in
            if needsFallback, deepLinkRouter.consumeLibraryFallback() {
                selectedTab = .library
                libraryPath = []
            }
        }
    }
}
