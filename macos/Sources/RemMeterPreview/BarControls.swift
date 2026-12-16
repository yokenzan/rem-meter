import AppKit
import RemMeterCore

@MainActor
struct BarControlActions {
    let togglePause: () -> Void
    let stop: () -> Void
    let move: (BarPosition) -> Void
}

@MainActor
final class BarControlsPanel {
    private let panel = NSPanel(
        contentRect: .zero,
        styleMask: [.borderless, .nonactivatingPanel],
        backing: .buffered,
        defer: true
    )
    private let controls = BarControlsView()
    private let hoverGrace: TimeInterval = 0.25
    private var leftHoverAt: TimeInterval?

    init() {
        panel.contentView = controls
        panel.level = .statusBar + 1
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isExcludedFromWindowsMenu = true
    }

    func update(
        snapshot: TimerEngine.Snapshot,
        position: BarPosition,
        barFrame: CGRect,
        workArea: CGRect,
        actions: BarControlActions
    ) {
        let mouse = NSEvent.mouseLocation
        if panel.isVisible {
            let overBar = barFrame.contains(mouse)
            let overControls = panel.frame.contains(mouse)
            if overBar || overControls {
                leftHoverAt = nil
            } else {
                let now = ProcessInfo.processInfo.systemUptime
                let leftAt = leftHoverAt ?? now
                leftHoverAt = leftAt
                if now - leftAt >= hoverGrace {
                    hide()
                    return
                }
            }
            controls.update(snapshot: snapshot, actions: actions)
            return
        }

        guard barFrame.contains(mouse) else { return }
        controls.update(snapshot: snapshot, actions: actions)
        let size = controls.preferredSize
        let origin: CGPoint
        switch position {
        case .right:
            origin = CGPoint(x: barFrame.minX - size.width, y: mouse.y - size.height / 2)
        case .left:
            origin = CGPoint(x: barFrame.maxX, y: mouse.y - size.height / 2)
        case .top:
            origin = CGPoint(x: mouse.x - size.width / 2, y: barFrame.minY - size.height)
        case .bottom:
            origin = CGPoint(x: mouse.x - size.width / 2, y: barFrame.maxY)
        }

        let frame = CGRect(
            x: max(workArea.minX, min(origin.x, workArea.maxX - size.width)),
            y: max(workArea.minY, min(origin.y, workArea.maxY - size.height)),
            width: size.width,
            height: size.height
        )
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()
    }

    func hide() {
        leftHoverAt = nil
        if panel.isVisible { panel.orderOut(nil) }
    }
}

private final class BarControlsView: NSVisualEffectView {
    private let timeLabel = NSTextField(labelWithString: "")
    private let pauseButton = BarButton(title: "Pause", action: #selector(togglePause))
    private let stopButton = BarButton(title: "Stop", action: #selector(stop))
    private let row = NSStackView()
    private var actions: BarControlActions?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        material = .popover
        blendingMode = .behindWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = 8

        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 6
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        timeLabel.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        timeLabel.alignment = .center
        row.addArrangedSubview(timeLabel)

        for button in [pauseButton, stopButton] {
            button.target = self
            row.addArrangedSubview(button)
        }

        let moveButtons: [(String, String, Selector)] = [
            ("arrow.left", "Move left", #selector(placeBarLeft)),
            ("arrow.up", "Move to top", #selector(placeBarTop)),
            ("arrow.down", "Move to bottom", #selector(placeBarBottom)),
            ("arrow.right", "Move right", #selector(placeBarRight))
        ]
        for (symbol, label, action) in moveButtons {
            let button = BarButton(title: label, action: action)
            button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
            button.imagePosition = .imageOnly
            button.toolTip = label
            button.setAccessibilityLabel(label)
            button.target = self
            row.addArrangedSubview(button)
        }

        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            row.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            timeLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 50),
            pauseButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 72)
        ])
    }

    required init?(coder: NSCoder) { nil }

    var preferredSize: CGSize {
        let size = row.fittingSize
        return CGSize(width: ceil(size.width) + 16, height: ceil(size.height) + 16)
    }

    func update(snapshot: TimerEngine.Snapshot, actions: BarControlActions) {
        self.actions = actions
        let display = snapshot.display
        let pauseTitle = snapshot.state == .paused ? "Resume" : "Pause"
        if timeLabel.stringValue != display { timeLabel.stringValue = display }
        if pauseButton.title != pauseTitle { pauseButton.title = pauseTitle }
    }

    @objc private func togglePause() { actions?.togglePause() }
    @objc private func stop() { actions?.stop() }
    @objc private func placeBarLeft() { actions?.move(.left) }
    @objc private func placeBarTop() { actions?.move(.top) }
    @objc private func placeBarBottom() { actions?.move(.bottom) }
    @objc private func placeBarRight() { actions?.move(.right) }
}

private final class BarButton: NSButton {
    init(title: String, action: Selector) {
        super.init(frame: .zero)
        self.title = title
        self.action = action
        bezelStyle = .rounded
    }

    required init?(coder: NSCoder) { nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
