public enum SevenSegment: Character {
    case a = "a", b = "b", c = "c", d = "d", e = "e", f = "f", g = "g"

    private static let digitPatterns: [Character: String] = [
        "0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg",
        "5": "acdfg", "6": "acdefg", "7": "abcf", "8": "abcdefg", "9": "abcdfg"
    ]

    public static func lit(for digit: Character) -> [Self] {
        (digitPatterns[digit] ?? "").compactMap { Self(rawValue: $0) }
    }
}
