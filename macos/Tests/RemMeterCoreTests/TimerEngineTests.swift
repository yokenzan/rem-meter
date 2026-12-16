import Foundation
import Testing
@testable import RemMeterCore

struct TimerEngineTests {
    private struct TimerFixture: Decodable {
        let scenarios: [Scenario]

        struct Scenario: Decodable {
            let name: String
            let thresholds: TimerEngine.Thresholds?
            let steps: [Step]
        }

        struct Step: Decodable {
            enum Action: String, Decodable {
                case start, pause, resume, stop
            }

            let t: Double
            let action: Action?
            let total: Int?
            let expect: Expected?

            func operation() throws -> TimerEngine.Action? {
                switch action {
                case .start: return .start(totalSeconds: try #require(total))
                case .pause: return .pause
                case .resume: return .resume
                case .stop: return .stop
                case nil: return nil
                }
            }
        }

        struct Expected: Decodable {
            let state: TimerEngine.State?
            let remainingSeconds: Int?
            let display: String?
            let progress: Double?
            let phase: TimerEngine.Phase?
            let completedEvents: Int?
        }
    }

    private struct PhaseFixture: Decodable {
        let cases: [PhaseCase]

        struct PhaseCase: Decodable {
            let progress: Double
            let paused: Bool
            let thresholds: TimerEngine.Thresholds?
            let phase: TimerEngine.Phase
        }
    }

    @Test func testTimerScenarios() throws {
        let fixture: TimerFixture = try loadFixture("timer-engine.json")
        for scenario in fixture.scenarios {
            var time = 0.0
            var timer = TimerEngine(thresholds: scenario.thresholds ?? .init(), now: { time })
            var completedEvents = 0

            for step in scenario.steps {
                time = step.t
                let snapshot = timer.update(try step.operation())
                if snapshot.didComplete { completedEvents += 1 }
                guard let expected = step.expect else { continue }
                let context = "\(scenario.name) (t=\(time))"
                if let state = expected.state {
                    #expect(snapshot.state == state, Comment(rawValue: context))
                }
                if let seconds = expected.remainingSeconds {
                    #expect(snapshot.remainingSeconds == seconds, Comment(rawValue: context))
                }
                if let display = expected.display {
                    #expect(snapshot.display == display, Comment(rawValue: context))
                }
                if let progress = expected.progress {
                    #expect(abs(snapshot.progress - progress) <= 1e-9, Comment(rawValue: context))
                }
                if let phase = expected.phase {
                    #expect(snapshot.phase == phase, Comment(rawValue: context))
                }
                if let count = expected.completedEvents {
                    #expect(completedEvents == count, Comment(rawValue: context))
                }
            }
        }
    }

    @Test func testProgressPhases() throws {
        let fixture: PhaseFixture = try loadFixture("progress-phase.json")
        for (index, testCase) in fixture.cases.enumerated() {
            let thresholds = testCase.thresholds ?? .init()
            #expect(
                thresholds.phase(for: testCase.progress, paused: testCase.paused) == testCase.phase,
                "Fixture case \(index + 1)"
            )
        }
    }
}
