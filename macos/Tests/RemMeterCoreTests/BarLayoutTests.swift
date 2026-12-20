import CoreGraphics
import Foundation
import Testing
@testable import RemMeterCore

struct BarLayoutTests {
    private struct Fixture: Decodable {
        let cases: [LayoutCase]

        struct LayoutCase: Decodable {
            let name: String
            let workArea: Rect
            let position: BarPosition?
            let appearance: Appearance?
            let rect: Rect
        }

        struct Rect: Decodable {
            let x: CGFloat
            let y: CGFloat
            let width: CGFloat
            let height: CGFloat

            var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
        }

        struct Appearance: Decodable {
            let barThickness: CGFloat?
            let lengthRatio: CGFloat?
            let edgeMargin: CGFloat?
        }
    }

    @Test func testBarLayout() throws {
        let fixture: Fixture = try loadFixture("bar-layout.json")
        for testCase in fixture.cases {
            let position = testCase.position ?? .right
            let frame = position.frame(
                in: testCase.workArea.cgRect,
                thickness: testCase.appearance?.barThickness ?? 20,
                lengthRatio: testCase.appearance?.lengthRatio ?? 0.8,
                margin: testCase.appearance?.edgeMargin ?? 10
            )
            let expected = testCase.rect
            let context = Comment(rawValue: "\(testCase.name) (\(position.rawValue))")
            #expect(abs(frame.minX - expected.x) <= 0.001, context)
            #expect(abs(frame.minY - expected.y) <= 0.001, context)
            #expect(abs(frame.width - expected.width) <= 0.001, context)
            #expect(abs(frame.height - expected.height) <= 0.001, context)
        }
    }
}
