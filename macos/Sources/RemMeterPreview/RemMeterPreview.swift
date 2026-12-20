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
    @Published var duration = 10
    @Published var position = BarPosition.right

    func togglePause() {
        switch snapshot?.state {
        case .running: snapshot = engine.update(.pause)
        case .paused: snapshot = engine.update(.resume)
        default:
            engine = TimerEngine()
            snapshot = engine.update(.start(totalSeconds: duration))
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
            Stepper("Duration: \(model.duration) s", value: $model.duration, in: 1...3600)
                .disabled(active)
            Picker("Bar position", selection: $model.position) {
                ForEach(BarPosition.allCases, id: \.self) { position in
                    Text(position.rawValue).tag(position)
                }
            }
            Text(active || state == .completed ? model.snapshot?.display ?? "" : readyDisplay)
                .font(.system(size: 48, design: .monospaced))
                .monospacedDigit()
                .accessibilityIdentifier("remainingTime")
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

    private var readyDisplay: String {
        String(format: "%d:%02d", model.duration / 60, model.duration % 60)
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
