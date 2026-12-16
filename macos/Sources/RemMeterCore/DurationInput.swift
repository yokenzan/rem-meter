import Foundation

public struct DurationInput: Equatable {
    public static let presets = [1, 5, 10, 15, 30, 60]

    public enum Key {
        case digit(Character)
        case left, right, backspace
    }

    public private(set) var digits: [Character] = Array("001000")
    public private(set) var cursor = 2

    public init() {}

    public init?(digits: String) {
        let characters = Array(digits)
        guard characters.count == 6, characters.allSatisfy({ $0.isASCII && $0.isNumber }) else {
            return nil
        }
        self.digits = characters
    }

    public var hours: Int { Int(String(digits[0..<2])) ?? 0 }
    public var minutes: Int { Int(String(digits[2..<4])) ?? 0 }
    public var seconds: Int { Int(String(digits[4..<6])) ?? 0 }
    public var totalSeconds: Int { hours * 3600 + minutes * 60 + seconds }
    public var isValid: Bool { totalSeconds > 0 }
    public var preview: String { TimerEngine.displayDuration(totalSeconds) }

    public func display(showCursor: Bool = false) -> String {
        digits.enumerated().map { index, digit in
            let value = showCursor && cursor == index ? "[\(digit)]" : String(digit)
            switch index {
            case 1: return value + "h"
            case 3: return value + "m"
            case 5: return value + "s"
            default: return value
            }
        }.joined()
    }

    public mutating func selectDigit(at index: Int) {
        guard digits.indices.contains(index) else { return }
        cursor = index
    }

    public mutating func apply(_ key: Key) {
        switch key {
        case .left:
            selectDigit(at: cursor - 1)
        case .right:
            selectDigit(at: cursor + 1)
        case .backspace:
            digits[cursor] = "0"
            selectDigit(at: cursor - 1)
        case .digit(let digit):
            guard digit.isASCII && digit.isNumber else { return }
            digits[cursor] = digit
            selectDigit(at: cursor + 1)
        }
    }

    public mutating func applyPreset(minutes: Int) {
        guard Self.presets.contains(minutes),
              let preset = Self(digits: String(format: "00%02d00", minutes)) else { return }
        self = preset
    }
}
