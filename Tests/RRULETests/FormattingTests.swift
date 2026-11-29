import Foundation
import Testing

@testable import RRULE

@Suite("English Formatting")
struct EnglishFormattingTests {
    @Test("Hourly recurrence with interval")
    func hourlyWithInterval() throws {
        #expect(try english("FREQ=HOURLY;INTERVAL=3") == "Every 3 hours")
        #expect(try english("FREQ=HOURLY") == "Hourly")
    }

    @Test("Daily recurrence variations")
    func dailyRecurrence() throws {
        #expect(try english("FREQ=DAILY") == "Daily")
        #expect(try english("FREQ=DAILY;INTERVAL=2") == "Every other day")
        #expect(try english("FREQ=DAILY;INTERVAL=3") == "Every 3 days")
    }

    @Test("Weekly recurrence with days of the week")
    func weeklyWithDays() throws {
        #expect(try english("FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE,FR") == "Every other week on Monday, Wednesday, and Friday, with weeks starting on Monday")
        #expect(try english("FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR") == "Weekly on weekdays")
        #expect(try english("FREQ=WEEKLY;BYDAY=SA,SU") == "Weekly on weekends")
    }

    @Test("Weekday order follows the locale first weekday")
    func weekdayOrder() throws {
        #expect(try localized("FREQ=WEEKLY;BYDAY=MO,SU", "en_US") == "Weekly on Sunday and Monday")
        #expect(try localized("FREQ=WEEKLY;BYDAY=MO,SU", "de_DE") == "Wöchentlich am Montag und Sonntag")
    }

    @Test("Monthly recurrence with positional days and month days")
    func monthlyRecurrence() throws {
        #expect(try english("FREQ=MONTHLY;BYDAY=1SU") == "Monthly on the first Sunday")
        #expect(try english("FREQ=MONTHLY;BYDAY=-1FR") == "Monthly on the last Friday")
        #expect(try english("FREQ=MONTHLY;BYMONTHDAY=15") == "Monthly on the 15th")
        #expect(try english("FREQ=MONTHLY;BYMONTHDAY=1,15") == "Monthly on the 1st and 15th")
        #expect(try english("FREQ=MONTHLY;BYMONTHDAY=-1") == "Monthly on the last day of the month")
        #expect(try english("FREQ=MONTHLY;BYMONTHDAY=-2") == "Monthly on the second to last day of the month")
    }

    @Test("Yearly recurrence")
    func yearlyRecurrence() throws {
        #expect(try english("FREQ=YEARLY") == "Annually")
        #expect(try english("FREQ=YEARLY;INTERVAL=4") == "Every 4 years")
        #expect(try english("FREQ=YEARLY;BYMONTH=7") == "Annually in July")
    }

    @Test("Time-of-day parts produce clauses")
    func timeOfDayParts() throws {
        #expect(try english("FREQ=DAILY;BYHOUR=9,17") == "Daily at 9 AM and 5 PM")
        #expect(try english("FREQ=DAILY;BYHOUR=9;BYMINUTE=30") == "Daily at 9:30 AM")
        #expect(try english("FREQ=HOURLY;BYMINUTE=0,30") == "Hourly at minutes 0 and 30")
        #expect(try english("FREQ=MINUTELY;BYSECOND=15") == "Every minute at second 15")
    }

    @Test("Year parts produce clauses")
    func yearParts() throws {
        #expect(try english("FREQ=YEARLY;BYWEEKNO=20;BYDAY=MO") == "Annually in week 20 of the year on Monday, with weeks starting on Monday")
        #expect(try english("FREQ=YEARLY;BYYEARDAY=100") == "Annually on day 100 of the year")
        #expect(try english("FREQ=YEARLY;BYYEARDAY=-1") == "Annually on the last day of the year")
    }

    @Test("Set positions produce a clause even with ordinal weekdays")
    func setPositions() throws {
        #expect(try english("FREQ=MONTHLY;BYDAY=1SU;BYSETPOS=1") == "Monthly on the first Sunday limited to the first occurrence")
    }

    @Test("End conditions: count and until")
    func endConditions() throws {
        #expect(try english("FREQ=DAILY;COUNT=5") == "Daily, 5 times")
        #expect(try english("FREQ=DAILY;COUNT=1") == "Daily, once")
        #expect(try english("FREQ=DAILY;UNTIL=20261231") == "Daily, until December 31, 2026")

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let until = try #require(
            calendar.date(
                from: DateComponents(
                    calendar: calendar,
                    year: 2026,
                    month: 12,
                    day: 31,
                    hour: 15,
                    minute: 30
                )
            )
        )
        let rule = RecurrenceRule(frequency: .daily, until: until)
        #expect(normalized(rule.localizedDescription(in: Locale(identifier: "en_US"))) == "Daily, until December 31, 2026 at 3:30 PM")
    }

    @Test("Duplicate list entries are normalized away")
    func duplicateEntries() throws {
        let rule = try #require(RecurrenceRule(parsing: "FREQ=WEEKLY;BYDAY=MO,MO"))
        #expect(rule.byWeekdays.count == 1)
        #expect(try english("FREQ=WEEKLY;BYDAY=MO,MO") == "Weekly on Monday")
    }

    @Test("Start date names the implied day")
    func startDateImpliedDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        // January 15, 2026 is a Thursday.
        let start = try #require(
            calendar.date(
                from: DateComponents(
                    calendar: calendar,
                    year: 2026,
                    month: 1,
                    day: 15
                )
            )
        )
        let locale = Locale(identifier: "en_US")
        let weekly = try #require(RecurrenceRule(parsing: "FREQ=WEEKLY"))
        #expect(weekly.localizedDescription(in: locale, startingAt: start) == "Weekly on Thursday")
        let monthly = try #require(RecurrenceRule(parsing: "FREQ=MONTHLY"))
        #expect(monthly.localizedDescription(in: locale, startingAt: start) == "Monthly on the 15th")
        let yearly = try #require(RecurrenceRule(parsing: "FREQ=YEARLY"))
        #expect(yearly.localizedDescription(in: locale, startingAt: start) == "Annually on January 15")
    }
}

@Suite("Week Start Formatting")
struct WeekStartFormattingTests {
    /// The RFC 5545 example pair in section 3.8.5.3,
    /// whose dates differ only because of `WKST`.
    static let mondayRule = "FREQ=WEEKLY;INTERVAL=2;COUNT=4;BYDAY=TU,SU;WKST=MO"
    static let sundayRule = "FREQ=WEEKLY;INTERVAL=2;COUNT=4;BYDAY=TU,SU;WKST=SU"

    @Test(
        "The RFC 5545 rules that differ only in WKST get different descriptions",
        arguments: [
            (
                "en_US",
                "Every other week on Tuesday and Sunday, with weeks starting on Monday, 4 times",
                "Every other week on Sunday and Tuesday, with weeks starting on Sunday, 4 times"
            ),
            (
                "de_DE",
                "Alle 2 Wochen am Dienstag und Sonntag, mit Wochenbeginn am Montag, 4-mal",
                "Alle 2 Wochen am Sonntag und Dienstag, mit Wochenbeginn am Sonntag, 4-mal"
            ),
            (
                "es_ES",
                "Cada 2 semanas el martes y el domingo, con semanas que empiezan el lunes, 4 veces",
                "Cada 2 semanas el domingo y el martes, con semanas que empiezan el domingo, 4 veces"
            ),
            (
                "fr_FR",
                "Toutes les 2 semaines le mardi et le dimanche, avec des semaines commençant le lundi, 4 fois",
                "Toutes les 2 semaines le dimanche et le mardi, avec des semaines commençant le dimanche, 4 fois"
            ),
            (
                "pt_BR",
                "Every other week on Tuesday and Sunday, with weeks starting on Monday, 4 times",
                "Every other week on Sunday and Tuesday, with weeks starting on Sunday, 4 times"
            ),
        ]
    )
    func rfcPair(localeIdentifier: String, monday: String, sunday: String) throws {
        let locale = Locale(identifier: localeIdentifier)
        let mondayRule = try RecurrenceRule.parse(Self.mondayRule)
        let sundayRule = try RecurrenceRule.parse(Self.sundayRule)
        #expect(mondayRule.localizedDescription(in: locale) == monday)
        #expect(sundayRule.localizedDescription(in: locale) == sunday)
        #expect(mondayRule.formatted(.recurrence(locale: locale)) == monday)
        #expect(sundayRule.formatted(RecurrenceRule.FormatStyle(locale: locale)) == sunday)
    }

    @Test("Every-week rules with weekdays don't name the week start")
    func everyWeek() throws {
        for weekStart in ["MO", "SU"] {
            let rule = "FREQ=WEEKLY;COUNT=4;BYDAY=TU,SU;WKST=\(weekStart)"
            #expect(try localized(rule, "en_US") == "Weekly on Sunday and Tuesday, 4 times")
            #expect(try localized(rule, "de_DE") == "Wöchentlich am Dienstag und Sonntag, 4-mal")
            #expect(try localized(rule, "es_ES") == "Semanalmente el martes y el domingo, 4 veces")
            #expect(try localized(rule, "fr_FR") == "Toutes les semaines le mardi et le dimanche, 4 fois")
        }
    }

    @Test("Rules whose dates don't depend on the week start don't name it")
    func unaffectedRules() throws {
        #expect(try english("FREQ=WEEKLY;INTERVAL=2;WKST=SU") == "Every other week")
        #expect(try english("FREQ=WEEKLY;BYDAY=MO;BYHOUR=9,17;BYSETPOS=1;WKST=SU") == "Weekly on Monday limited to the first occurrence at 9 AM and 5 PM")
        #expect(try english("FREQ=MONTHLY;BYDAY=MO,TU;BYSETPOS=1;WKST=SU") == "Monthly on Monday and Tuesday limited to the first occurrence")
    }

    @Test("Weekly positional selection names the week start")
    func weeklySetPositions() throws {
        #expect(
            try english("FREQ=WEEKLY;BYDAY=SU,MO;BYSETPOS=1")
                == "Weekly on Monday and Sunday limited to the first occurrence, with weeks starting on Monday"
        )
        #expect(
            try english("FREQ=WEEKLY;BYDAY=SU,MO;BYSETPOS=1;WKST=SU")
                == "Weekly on Sunday and Monday limited to the first occurrence, with weeks starting on Sunday"
        )
        #expect(
            try localized("FREQ=WEEKLY;BYDAY=SU,MO;BYSETPOS=1;WKST=SU", "de_DE")
                == "Wöchentlich am Sonntag und Montag beschränkt auf das erste Vorkommen, mit Wochenbeginn am Sonntag"
        )
    }

    @Test("Week numbers name the week start")
    func weekNumbers() throws {
        let rule = "FREQ=YEARLY;BYWEEKNO=1;BYDAY=TU;WKST=SU"
        #expect(try localized(rule, "en_US") == "Annually in week 1 of the year on Tuesday, with weeks starting on Sunday")
        #expect(try localized(rule, "de_DE") == "Jährlich in Woche 1 des Jahres am Dienstag, mit Wochenbeginn am Sonntag")
        #expect(try localized(rule, "es_ES") == "Anualmente en la semana 1 del año el martes, con semanas que empiezan el domingo")
        #expect(try localized(rule, "pt_BR") == "Annually in week 1 of the year on Tuesday, with weeks starting on Sunday")
    }

    @Test("The week start clause comes before the end of the rule")
    func untilAfterWeekStart() throws {
        #expect(
            try english("FREQ=WEEKLY;INTERVAL=2;UNTIL=20261231;BYDAY=MO")
                == "Every other week on Monday, with weeks starting on Monday, until December 31, 2026"
        )
    }
}
