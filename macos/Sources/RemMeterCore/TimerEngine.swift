import Foundation

public struct TimerEngine {
    public enum State: String, Decodable {
        case idle, running, paused, completed, stopped
    }

    public enum Action {
        case start(totalSeconds: Int)
        case pause, resume, stop
    }

    public enum Phase: String, Decodable {
        case normal, warning, danger, paused
    }

    public struct Thresholds: Decodable {
        public let warning: Double
        public let danger: Double

        public init(warning: Double = 0.6, danger: Double = 0.8) {
            self.warning = warning
            self.danger = danger
        }

        public func phase(for progress: Double, paused: Bool) -> Phase {
            if paused { return .paused }
            if progress >= danger { return .danger }
            if progress >= warning { return .warning }
            return .normal
        }
    }

    public struct Snapshot {
        public let state: State
        public let remainingSeconds: Int
        public let progress: Double
        public let phase: Phase
        public let didComplete: Bool

        public var display: String { TimerEngine.displayDuration(remainingSeconds) }
    }

    static func displayDuration(_ totalSeconds: Int) -> String {
        let hours = totalSeconds / 3600
        let minutes = totalSeconds / 60 % 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    private let now: () -> TimeInterval
    private let thresholds: Thresholds
    private var state = State.idle
    private var totalSeconds = 0
    private var accumulated: TimeInterval = 0
    private var resumedAt: TimeInterval = 0

    public init(
        thresholds: Thresholds = Thresholds(),
        now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
    ) {
        self.thresholds = thresholds
        self.now = now
    }

    /// Samples the clock once. The caller schedules updates while the timer is running.
    public mutating func update(_ action: Action? = nil) -> Snapshot {
        let time = now()
        var elapsed = state == .running ? accumulated + (time - resumedAt) : accumulated
        let didComplete = state == .running && elapsed >= Double(totalSeconds)
        if didComplete {
            elapsed = Double(totalSeconds)
            accumulated = elapsed
            state = .completed
        }

        switch (state, action) {
        case (.idle, .start(let total)) where (1...362_439).contains(total):
            totalSeconds = total
            resumedAt = time
            state = .running
        case (.running, .pause):
            accumulated = elapsed
            state = .paused
        case (.paused, .resume):
            resumedAt = time
            state = .running
        case (.running, .stop), (.paused, .stop):
            accumulated = elapsed
            state = .stopped
        default:
            break
        }

        let progress = totalSeconds > 0 ? elapsed / Double(totalSeconds) : 0
        return Snapshot(
            state: state,
            remainingSeconds: Int(ceil(Double(totalSeconds) - elapsed)),
            progress: progress,
            phase: thresholds.phase(for: progress, paused: state == .paused),
            didComplete: didComplete
        )
    }
}
