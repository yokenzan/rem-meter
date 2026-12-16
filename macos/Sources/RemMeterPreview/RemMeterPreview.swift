import AppKit
import SwiftUI
import RemMeterCore

@main
struct RemMeterPreview: App {
    var body: some Scene {
        Window("RemMeter Preview", id: "preview") {
            TimerPreview()
                .onAppear {
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                }
        }
        .windowResizability(.contentSize)
    }
}

@MainActor
private final class PreviewModel: ObservableObject {
    let bar = TimerBarPanel()
    var engine = TimerEngine()
    @Published var snapshot: TimerEngine.Snapshot?
    @Published var duration = DurationInput()
    @Published var showsInvalidDuration = false
    @Published var position = BarPosition.right

    func togglePause() {
        switch snapshot?.state {
        case .running: snapshot = engine.update(.pause)
        case .paused: snapshot = engine.update(.resume)
        default:
            guard duration.isValid else {
                showsInvalidDuration = true
                return
            }
            showsInvalidDuration = false
            engine = TimerEngine()
            snapshot = engine.update(.start(totalSeconds: duration.totalSeconds))
        }
    }

    func stop() {
        snapshot = engine.update(.stop)
    }
}

private struct TimerPreview: View {
    @StateObject private var model = PreviewModel()

    private var state: TimerEngine.State { model.snapshot?.state ?? .idle }
    private var active: Bool { state == .running || state == .paused }

    var body: some View {
        VStack(spacing: 16) {
            DurationDisplay(text: model.duration.display(), input: $model.duration, editable: !active)
                .frame(width: DurationDisplay.width(for: model.duration.display()), height: DurationDisplay.height)
            HStack(spacing: 4) {
                ForEach(DurationInput.presets, id: \.self) { minutes in
                    Button(localized("QuickTimeLabel").replacingOccurrences(of: "{0}", with: String(minutes))) {
                        model.duration.applyPreset(minutes: minutes)
                    }
                    .controlSize(.small)
                }
            }
            .disabled(active)
            Picker("Bar position", selection: $model.position) {
                ForEach(BarPosition.allCases, id: \.self) { position in
                    Text(position.rawValue).tag(position)
                }
            }
            let display = active ? model.snapshot?.display ?? model.duration.preview : model.duration.preview
            DurationDisplay(text: display)
                .frame(width: DurationDisplay.width(for: "100:00:00"), height: DurationDisplay.height)
                .accessibilityIdentifier("remainingTime")
            if model.showsInvalidDuration {
                Text(localized("ErrorInvalidDuration"))
                    .foregroundStyle(.red)
            }
            ProgressView(value: model.snapshot?.progress ?? 0)
                .tint(progressColor)
            HStack {
                Button(state == .running ? "Pause" : state == .paused ? "Resume" : "Start") {
                    model.togglePause()
                }
                .keyboardShortcut(.defaultAction)
                Button("Stop") { model.stop() }
                    .disabled(!active)
            }
        }
        .padding(24)
        .frame(width: 320)
        .onChange(of: model.duration) { _, _ in
            if model.duration.isValid { model.showsInvalidDuration = false }
        }
        .onChange(of: model.position) { _, _ in updateBar() }
        .onChange(of: state) { _, _ in updateBar() }
        .onDisappear { model.bar.hide() }
        .task {
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(50))
                } catch {
                    return
                }
                if state == .running { model.snapshot = model.engine.update() }
                if active { updateBar() }
            }
        }
    }

    private func localized(_ key: String) -> String {
        Bundle.module.localizedString(forKey: key, value: nil, table: nil)
    }

    private var progressColor: Color {
        Color(nsColor: (model.snapshot?.phase ?? .normal).barColor)
    }

    private func updateBar() {
        model.bar.update(
            snapshot: model.snapshot,
            position: model.position,
            actions: BarControlActions(
                togglePause: { [weak model] in model?.togglePause() },
                stop: { [weak model] in model?.stop() },
                move: { [weak model] position in model?.position = position }
            )
        )
    }
}
