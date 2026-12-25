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

    @Test func seededFilterInvariantsHoldAcrossRandomUnicodeInputs() {
        let alphabet: [String] = [
            "0", "1", "2", "5", "9", ".", ",", "-", "+", " ", "a", "Z", "x", "١", "٢", "💪"
        ]
        var rng = SeededRandomNumberGenerator(seed: 0x4E55_4D50)
        for _ in 0..<200 {
            let length = Int.random(in: 0...16, using: &rng)
            let input = (0..<length).map { _ in alphabet[Int.random(in: 0..<alphabet.count, using: &rng)] }.joined()

            let integer = parser.filterInteger(input)
            #expect(integer.allSatisfy { $0.isASCII && $0.isNumber })

            for (localeID, separator) in [("en_US", "."), ("uk_UA", ",")] {
                let locale = Locale(identifier: localeID)
                let decimal = parser.filterDecimal(input, locale: locale)
                let separatorChar = Character(separator)
                let separatorCount = decimal.filter { $0 == separatorChar }.count
                #expect(separatorCount <= 1)
                #expect(decimal.allSatisfy { ($0.isASCII && $0.isNumber) || $0 == separatorChar })
                if let sepIndex = decimal.firstIndex(of: separatorChar) {
                    let fraction = decimal[decimal.index(after: sepIndex)...]
                    #expect(fraction.count <= 2)
                }
                if !decimal.isEmpty && decimal != separator {
                    #expect(parser.filterDecimal(decimal, locale: locale) == decimal)
                }
            }
        }
    }
}
