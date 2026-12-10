import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct WorkoutPreferencesStoreTests {
    @Test func appLanguageSurvivesRelaunchAndRespectsTheStoreNamespace() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test")
        #expect(store.makePreferences().appLanguage == .system)
        for language in AppLanguage.allCases {
            store.makePreferences().appLanguage = language
            #expect(store.makePreferences().appLanguage == language)
        }
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().appLanguage == .system)
        defaults.set("unknown", forKey: "UI-test.appLanguage")
        #expect(store.makePreferences().appLanguage == .system)
    }

    @Test func weightUnitsPersistWithIsolatedNamespacesAndSafeDefaults() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test")
        let preferences = store.makePreferences()
        #expect(preferences.weightUnit == .kilograms)
        preferences.weightUnit = .pounds
        #expect(store.makePreferences().weightUnit == .pounds)
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().weightUnit == .kilograms)
        #expect(WorkoutPreferencesStore(defaults: defaults, namespace: "Other-test").makePreferences().weightUnit == .kilograms)
        preferences.weightUnit = .kilograms
        #expect(store.makePreferences().weightUnit == .kilograms)
        defaults.set("unknown", forKey: "UI-test.weightUnit")
        #expect(store.makePreferences().weightUnit == .kilograms)
    }

    @Test func remindersPersistTimeIndependentlyOfEnabledAndTimerSound() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WorkoutPreferencesStore(defaults: defaults)
        let preferences = store.makePreferences()
        #expect(!preferences.areWorkoutRemindersEnabled)
        #expect(preferences.workoutReminderTime.label == "13:00")
        preferences.areWorkoutRemindersEnabled = true
        preferences.workoutReminderTime = WorkoutReminderTime(minutes: 810)
        #expect(store.makePreferences().areWorkoutRemindersEnabled)
        preferences.areWorkoutRemindersEnabled = false
        let reloaded = store.makePreferences()
        #expect(!reloaded.areWorkoutRemindersEnabled)
        #expect(reloaded.workoutReminderTime.label == "13:30")
        #expect(reloaded.isTimerSoundEnabled)
        defaults.set(1440, forKey: "workoutReminderMinutes")
        #expect(store.makePreferences().workoutReminderTime.label == "13:00")
    }

    @Test func reminderNamespacesStayIndependent() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let isolated = WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences()
        isolated.areWorkoutRemindersEnabled = true
        isolated.workoutReminderTime = WorkoutReminderTime(minutes: 0)
        for namespace in [nil, "Other-test"] as [String?] {
            let untouched = WorkoutPreferencesStore(defaults: defaults, namespace: namespace).makePreferences()
            #expect(!untouched.areWorkoutRemindersEnabled)
            #expect(untouched.workoutReminderTime.label == "13:00")
        }
        let restored = WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences()
        #expect(restored.areWorkoutRemindersEnabled)
        #expect(restored.workoutReminderTime.label == "00:00")
    }

    @Test func timerSoundDefaultsOnAndSurvivesStoreRecreation() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let preferences = WorkoutPreferencesStore(defaults: defaults).makePreferences()
        #expect(preferences.isTimerSoundEnabled)
        preferences.isTimerSoundEnabled = false
        let reloaded = WorkoutPreferencesStore(defaults: defaults).makePreferences()
        #expect(!reloaded.isTimerSoundEnabled)
        reloaded.isTimerSoundEnabled = true
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().isTimerSoundEnabled)
    }

    @Test func uiTestNamespaceDoesNotChangeAppPreferences() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let isolated = WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences()
        isolated.isTimerSoundEnabled = false
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().isTimerSoundEnabled)
        #expect(WorkoutPreferencesStore(defaults: defaults, namespace: "Other-test").makePreferences().isTimerSoundEnabled)
        #expect(!WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences().isTimerSoundEnabled)
    }

    @Test func keepScreenAwakeDefaultsOnPersistsAndRespectsNamespace() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let preferences = WorkoutPreferencesStore(defaults: defaults).makePreferences()
        #expect(preferences.keepsScreenAwake)
        preferences.keepsScreenAwake = false
        let reloaded = WorkoutPreferencesStore(defaults: defaults).makePreferences()
        #expect(!reloaded.keepsScreenAwake)
        reloaded.keepsScreenAwake = true
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().keepsScreenAwake)

        let isolated = WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences()
        isolated.keepsScreenAwake = false
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().keepsScreenAwake)
        #expect(WorkoutPreferencesStore(defaults: defaults, namespace: "Other-test").makePreferences().keepsScreenAwake)
        #expect(!WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences().keepsScreenAwake)
    }

    @Test func weeklyStreakGoalDefaultsToThreeClampsAndRespectsNamespace() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let preferences = WorkoutPreferencesStore(defaults: defaults).makePreferences()
        #expect(preferences.weeklyStreakGoal == 3)
        preferences.weeklyStreakGoal = 5
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().weeklyStreakGoal == 5)

        preferences.weeklyStreakGoal = 0
        #expect(preferences.weeklyStreakGoal == 1)
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().weeklyStreakGoal == 1)

        preferences.weeklyStreakGoal = 99
        #expect(preferences.weeklyStreakGoal == 7)
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().weeklyStreakGoal == 7)

        defaults.set(0, forKey: "UI-test.weeklyStreakGoal")
        #expect(WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences().weeklyStreakGoal == 1)
        defaults.set(42, forKey: "Other-test.weeklyStreakGoal")
        #expect(WorkoutPreferencesStore(defaults: defaults, namespace: "Other-test").makePreferences().weeklyStreakGoal == 7)
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().weeklyStreakGoal == 7)
    }

    @Test func appleHealthDefaultsOffPersistsAndRespectsNamespace() throws {
        let suite = "WorkoutPreferencesTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let preferences = WorkoutPreferencesStore(defaults: defaults).makePreferences()
        #expect(!preferences.isAppleHealthEnabled)
        preferences.isAppleHealthEnabled = true
        #expect(WorkoutPreferencesStore(defaults: defaults).makePreferences().isAppleHealthEnabled)

        let isolated = WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences()
        #expect(!isolated.isAppleHealthEnabled)
        isolated.isAppleHealthEnabled = true
        #expect(WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences().isAppleHealthEnabled)
        #expect(!WorkoutPreferencesStore(defaults: defaults, namespace: "Other-test").makePreferences().isAppleHealthEnabled)
        preferences.isAppleHealthEnabled = false
        #expect(!WorkoutPreferencesStore(defaults: defaults).makePreferences().isAppleHealthEnabled)
        #expect(WorkoutPreferencesStore(defaults: defaults, namespace: "UI-test").makePreferences().isAppleHealthEnabled)
    }
}
