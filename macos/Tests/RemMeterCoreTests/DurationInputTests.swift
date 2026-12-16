import Testing
@testable import RemMeterCore

struct DurationInputTests {
    private struct Fixture: Decodable {
        struct Example: Decodable {
            let value: String?
            let display: String?
            let start: String?
            let keys: [String]?
            let expect: String?
            let minutes: Int?
            let hours: Int?
            let seconds: Int?
            let totalSeconds: Int?
            let preview: String?
            let result: String?
        }

        struct Segments: Decodable {
            let digit: String
            let segments: String
        }

        let render: [Example]
        let initial: [Example]
        let editor: [Example]
        let evaluate: [Example]
        let quickPresets: [Example]
        let segments: [Segments]
    }

    @Test func durationInputFixtures() throws {
        let fixture: Fixture = try loadFixture("duration-input.json")
        for example in fixture.render {
            let input = try inputFor(example)
            #expect(input.display() == example.display)
        }
        for example in fixture.initial {
            let input = try inputFor(example)
            #expect(input.display(showCursor: true) == example.expect)
        }
        for example in fixture.editor {
            var input = try inputFor(example)
            for token in try #require(example.keys) {
                if let key = fixtureKey(token) { input.apply(key) }
            }
            #expect(input.display(showCursor: true) == example.expect)
        }
        for example in fixture.evaluate {
            let input = try inputFor(example)
            #expect(input.isValid == (example.result == "ok"))
            #expect(input.totalSeconds == (example.totalSeconds ?? 0))
            #expect(input.preview == example.preview)
            if let hours = example.hours { #expect(input.hours == hours) }
            if let minutes = example.minutes { #expect(input.minutes == minutes) }
            if let seconds = example.seconds { #expect(input.seconds == seconds) }
        }
        #expect(DurationInput.presets == fixture.quickPresets.compactMap(\.minutes))
        for example in fixture.quickPresets {
            var input = try inputFor(example)
            input.applyPreset(minutes: try #require(example.minutes))
            #expect(input.display(showCursor: true) == example.expect)
        }
        for example in fixture.segments {
            let digit = try #require(example.digit.first)
            #expect(String(SevenSegment.lit(for: digit).map(\.rawValue)) == example.segments)
        }
    }

    private func inputFor(_ example: Fixture.Example) throws -> DurationInput {
        if let value = example.value { return try #require(DurationInput(digits: value)) }
        let start = try #require(example.start)
        let digits = start.filter(\.isNumber)
        let beforeCursor = start.prefix { $0 != "[" }.filter(\.isNumber)
        var input = try #require(DurationInput(digits: digits))
        input.selectDigit(at: beforeCursor.count)
        return input
    }

    private func fixtureKey(_ token: String) -> DurationInput.Key? {
        switch token {
        case "Left": return .left
        case "Right": return .right
        case "Backspace": return .backspace
        default:
            let characters = token.hasPrefix("Numpad") ? String(token.dropFirst(6)) : token
            guard characters.count == 1, let digit = characters.first else { return nil }
            return .digit(digit)
        }
    }
}
