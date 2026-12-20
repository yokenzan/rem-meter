import AppKit
import RemMeterCore

@MainActor
final class TimerBarPanel {
    private let view = TimerBarView()
    private let controls = BarControlsPanel()
    private var requestedFrame: CGRect?
    private let panel = NSPanel(
        contentRect: .zero,
        styleMask: [.borderless, .nonactivatingPanel],
        backing: .buffered,
        defer: true
    )

    init() {
        panel.contentView = view
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isExcludedFromWindowsMenu = true
    }

    func update(snapshot: TimerEngine.Snapshot?, position: BarPosition, actions: BarControlActions) {
        guard let snapshot, snapshot.state == .running || snapshot.state == .paused,
              let screen = NSApp.keyWindow?.screen ?? panel.screen ?? NSScreen.main else {
            hide()
            return
        }

        let area = screen.visibleFrame
        let frame = position.frame(in: CGRect(origin: .zero, size: area.size))
        let screenFrame = CGRect(
            x: area.minX + frame.minX,
            y: area.maxY - frame.maxY,
            width: frame.width,
            height: frame.height
        )
        // AppKit can round the frame we request. Compare successive requests
        // so rounding cannot close the controls on every timer tick.
        if requestedFrame != screenFrame {
            requestedFrame = screenFrame
            controls.hide()
            panel.setFrame(screenFrame, display: true)
        }

        view.update(snapshot: snapshot, vertical: position.isVertical)
        if !panel.isVisible { panel.orderFrontRegardless() }
        controls.update(
            snapshot: snapshot, position: position, barFrame: panel.frame, workArea: area, actions: actions
        )
    }

    func hide() {
        requestedFrame = nil
        controls.hide()
        if panel.isVisible { panel.orderOut(nil) }
    }
}

private final class TimerBarView: NSView {
    private var snapshot: TimerEngine.Snapshot?
    private var vertical = true
    private var dangerStartedAt: TimeInterval?

    func update(snapshot: TimerEngine.Snapshot, vertical: Bool) {
        if snapshot.phase != .danger {
            dangerStartedAt = nil
        } else if self.snapshot?.phase != .danger {
            dangerStartedAt = ProcessInfo.processInfo.systemUptime
        }
        self.snapshot = snapshot
        self.vertical = vertical
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let snapshot else { return }
        let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 2, yRadius: 2)
        NSGraphicsContext.saveGraphicsState()
        outline.addClip()
        NSColor.black.withAlphaComponent(64.0 / 255).setFill()
        bounds.fill()

        var fill = bounds
        if vertical {
            fill.size.height *= snapshot.progress
        } else {
            fill.size.width *= snapshot.progress
        }
        snapshot.phase.barColor.withAlphaComponent(progressOpacity).setFill()
        fill.fill()
        NSGraphicsContext.restoreGraphicsState()

        NSColor.white.withAlphaComponent(128.0 / 255).setStroke()
        outline.lineWidth = 1
        outline.stroke()
    }

    private var progressOpacity: CGFloat {
        guard let dangerStartedAt else { return 1 }
        let elapsed = ProcessInfo.processInfo.systemUptime - dangerStartedAt
        let cycle = elapsed.truncatingRemainder(dividingBy: 1)
        return 0.3 + 0.7 * abs(2 * cycle - 1)
    }
}

extension TimerEngine.Phase {
    var barColor: NSColor {
        switch self {
        case .normal: NSColor(srgbRed: 76.0 / 255, green: 175.0 / 255, blue: 80.0 / 255, alpha: 1)
        case .warning: NSColor(srgbRed: 1, green: 165.0 / 255, blue: 0, alpha: 1)
        case .danger: NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
        case .paused: NSColor(srgbRed: 72.0 / 255, green: 61.0 / 255, blue: 139.0 / 255, alpha: 1)
        }
    }
}
