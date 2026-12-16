import Foundation

func loadFixture<T: Decodable>(_ filename: String) throws -> T {
    let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // RemMeterCoreTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // macos
        .deletingLastPathComponent()
    let url = repository.appendingPathComponent("spec/fixtures").appendingPathComponent(filename)
    return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
}
