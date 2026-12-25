import Foundation
import UserNotifications
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SystemWorkoutNotificationTests {
    @Test func restAlertUsesOneShotDeadlineAndItsOwnIdentifier() throws {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let id = WorkoutRestAlerts.requestPrefix + UUID().uuidString
        let request = try #require(SystemWorkoutNotificationClient.restNotificationRequest(
            id: id, deadline: now.addingTimeInterval(45), now: now, locale: Locale(identifier: "uk")
        ))
        let trigger = try #require(request.trigger as? UNTimeIntervalNotificationTrigger)
        #expect(request.identifier == id)
        #expect(request.content.title == "Відпочинок завершено")
        #expect(request.content.body == "Час наступного підходу")
        #expect(!WorkoutReminderRequest.identifiers.contains(request.identifier))
        #expect(!trigger.repeats)
        #expect(trigger.timeInterval == 45)
        #expect(request.content.sound == UNNotificationSound(named: UNNotificationSoundName("rest-complete.wav")))
        #expect(request.content.interruptionLevel == .active)
        #expect(SystemWorkoutNotificationClient.restNotificationRequest(id: id, deadline: now, now: now, locale: .current) == nil)
    }

    @Test func requestUsesWeeklyLocalTimeAndSystemSoundWithoutBadge() throws {
        let planned = WorkoutReminderRequest(weekday: 7, time: WorkoutReminderTime(minutes: 795))
        let request = SystemWorkoutNotificationClient.notificationRequest(for: planned, locale: Locale(identifier: "uk"))
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(request.identifier == planned.identifier)
        #expect(request.content.title == "День тренування")
        #expect(request.content.body == "На сьогодні заплановано тренування.")
        #expect(request.content.sound != nil)
        #expect(request.content.badge == nil)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.weekday == 7)
        #expect(trigger.dateComponents.hour == 13)
        #expect(trigger.dateComponents.minute == 15)
        #expect(trigger.dateComponents.timeZone == nil)
        #expect(trigger.dateComponents.year == nil)
        #expect(trigger.dateComponents.day == nil)
    }

    @Test func timeAlreadyPassedTodaySchedulesTheFollowingWeek() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        // Monday, June 1, 2026 10:00 UTC (weekday == 2).
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 10)))
        let expectedNext = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 8, hour: 0)))
        let weekday = calendar.component(.weekday, from: now)
        let request = SystemWorkoutNotificationClient.notificationRequest(
            for: WorkoutReminderRequest(weekday: weekday, time: WorkoutReminderTime(minutes: 0)), locale: .current
        )
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.weekday == weekday)
        #expect(trigger.dateComponents.hour == 0)
        #expect(trigger.dateComponents.minute == 0)
        let next = try #require(calendar.nextDate(after: now, matching: trigger.dateComponents, matchingPolicy: .nextTime))
        #expect(next > now)
        #expect(calendar.component(.weekday, from: next) == weekday)
        #expect(next == expectedNext)
    }
}
