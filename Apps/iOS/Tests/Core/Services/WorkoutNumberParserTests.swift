import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct WorkoutNumberParserTests {
    let parser = WorkoutNumberParser()

    @Test func rejectsPartialOverflowAndInvalidIntegers() {
        for text in ["", " ", "-1", "+1", "1.5", "1e2", "999999999999999999999", "12x"] {
            #expect(parser.integer(text, minimum: 1) == nil)
        }
        #expect(parser.integer("0", minimum: 1) == nil)
        #expect(parser.integer("0", minimum: 0) == 0)
        #expect(parser.integer("15", minimum: 15) == 15)
    }

    @Test func parsesLocalDecimalsWithoutPartialOrNonfiniteValues() {
        #expect(parser.weight("12,25", locale: Locale(identifier: "uk_UA")) == 12.25)
        #expect(parser.weight("12.25", locale: Locale(identifier: "en_US")) == 12.25)
        for text in ["", "-1", "nan", "inf", "1e3", "1.001", "1.", "1,000.5", ".5"] {
            #expect(parser.weight(text, locale: Locale(identifier: "en_US")) == nil)
        }
    }

    @Test func filtersIntegerInputToAsciiDigitsOnly() {
        #expect(parser.filterInteger("") == "")
        #expect(parser.filterInteger("120") == "120")
        #expect(parser.filterInteger("abc") == "")
        #expect(parser.filterInteger("12 reps") == "12")
        #expect(parser.filterInteger("-5") == "5")
        #expect(parser.filterInteger("12.5") == "125")
        #expect(parser.filterInteger("١٢3💪") == "3")
    }

    @Test func filtersDecimalInputWithSingleLocalizedSeparatorAndTwoFractionDigits() {
        let enUS = Locale(identifier: "en_US")
        let ukUA = Locale(identifier: "uk_UA")

        #expect(parser.filterDecimal("", locale: enUS) == "")
        #expect(parser.filterDecimal("45", locale: enUS) == "45")
        #expect(parser.filterDecimal("25.", locale: enUS) == "25.")
        #expect(parser.filterDecimal(".5", locale: enUS) == ".5")
        #expect(parser.filterDecimal("25.5", locale: enUS) == "25.5")
        #expect(parser.filterDecimal("25.559", locale: enUS) == "25.55")
        #expect(parser.filterDecimal("25..5", locale: enUS) == "25.5")
        #expect(parser.filterDecimal("60.5 kg", locale: enUS) == "60.5")
        #expect(parser.filterDecimal("abc", locale: enUS) == "")
        #expect(parser.filterDecimal("25,5", locale: enUS) == "25.5")

        #expect(parser.filterDecimal("25.5", locale: ukUA) == "25,5")
        #expect(parser.filterDecimal("25,559", locale: ukUA) == "25,55")
        #expect(parser.filterDecimal("25,,5", locale: ukUA) == "25,5")
    }
}
