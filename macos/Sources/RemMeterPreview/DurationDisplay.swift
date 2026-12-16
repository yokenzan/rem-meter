import AppKit
import RemMeterCore
import SwiftUI

struct DurationDisplay: NSViewRepresentable {
    let text: String
    var input: Binding<DurationInput>?
    var editable = false

    static let digitWidth: CGFloat = 24
    static let narrowWidth: CGFloat = 12
    static let height: CGFloat = 42

    static func width(for text: String) -> CGFloat {
        text.reduce(0) { width, character in width + cellWidth(character) }
    }

    fileprivate static func cellWidth(_ character: Character) -> CGFloat {
        character.isNumber ? digitWidth : narrowWidth
    }

    func makeNSView(context: Context) -> DurationDisplayView {
        DurationDisplayView()
    }

    func updateNSView(_ view: DurationDisplayView, context: Context) {
        view.configure(text: text, input: input, editable: editable)
    }
}

final class DurationDisplayView: NSView {
    private var text = ""
    private var input: Binding<DurationInput>?
    private var editable = false

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { editable }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard editable else { return }
        window?.makeFirstResponder(self)
    }

    func configure(text: String, input: Binding<DurationInput>?, editable: Bool) {
        let valueChanged = self.text != text
        self.text = text
        self.input = input
        self.editable = editable
        if valueChanged { invalidateIntrinsicContentSize() }
        setAccessibilityElement(true)
        setAccessibilityRole(input == nil ? .staticText : .textField)
        setAccessibilityValue(text)
        needsDisplay = true
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: DurationDisplay.width(for: text), height: DurationDisplay.height)
    }

    override func mouseDown(with event: NSEvent) {
        guard editable, let input else { return }
        window?.makeFirstResponder(self)
        let mouseX = convert(event.locationInWindow, from: nil).x
        var x = (bounds.width - intrinsicContentSize.width) / 2
        var index = 0
        for character in text {
            let nextX = x + DurationDisplay.cellWidth(character)
            if character.isNumber {
                if mouseX >= x && mouseX < nextX {
                    input.wrappedValue.selectDigit(at: index)
                    return
                }
                index += 1
            }
            x = nextX
        }
    }

    override func keyDown(with event: NSEvent) {
        guard editable, let input else {
            super.keyDown(with: event)
            return
        }
        let modifiers = event.modifierFlags
        switch event.keyCode {
        case 48:
            if modifiers.contains(.shift) { window?.selectPreviousKeyView(self) }
            else { window?.selectNextKeyView(self) }
            return
        case 36, 76:
            super.keyDown(with: event)
            return
        default:
            break
        }

        guard modifiers.intersection([.command, .control, .option]).isEmpty else { return }
        switch event.keyCode {
        case 51: input.wrappedValue.apply(.backspace)
        case 123: input.wrappedValue.apply(.left)
        case 124: input.wrappedValue.apply(.right)
        default:
            if let characters = event.characters, characters.count == 1, let digit = characters.first {
                input.wrappedValue.apply(.digit(digit))
            }
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let cursor = input?.wrappedValue.cursor
        var x = (bounds.width - intrinsicContentSize.width) / 2
        var index = 0
        for character in text {
            let width = DurationDisplay.cellWidth(character)
            if character.isNumber {
                let selected = cursor == index
                if selected {
                    NSColor.labelColor.setFill()
                    CGRect(x: x, y: 0, width: width, height: bounds.height).fill()
                }

                let color: NSColor
                if selected {
                    color = .windowBackgroundColor
                } else {
                    color = input == nil ? .systemRed : .labelColor
                }
                color.setFill()
                Self.drawDigit(character, at: CGPoint(x: x + 3, y: 4))
                index += 1
            } else if character == ":" {
                NSColor.systemRed.setFill()
                for y: CGFloat in [13, 25] {
                    NSBezierPath(ovalIn: CGRect(x: x + 4, y: y, width: 4, height: 4)).fill()
                }
            } else {
                String(character).draw(
                    at: CGPoint(x: x + 1, y: 22),
                    withAttributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.secondaryLabelColor]
                )
            }
            x += width
        }
    }

    private static func drawDigit(_ digit: Character, at origin: CGPoint) {
        for segment in SevenSegment.lit(for: digit) {
            guard let vertices = polygons[segment], let first = vertices.first else { continue }
            let path = NSBezierPath()
            path.move(to: CGPoint(x: origin.x + first.x, y: origin.y + first.y))
            for vertex in vertices.dropFirst() {
                path.line(to: CGPoint(x: origin.x + vertex.x, y: origin.y + vertex.y))
            }
            path.close()
            path.fill()
        }
    }

    private static func points(_ coordinates: [(CGFloat, CGFloat)]) -> [CGPoint] {
        coordinates.map { CGPoint(x: $0.0, y: $0.1) }
    }

    private static let polygons: [SevenSegment: [CGPoint]] = [
        .a: points([(2, 2), (4, 0), (14, 0), (16, 2), (14, 4), (4, 4)]),
        .b: points([(16, 3), (18, 5), (18, 14), (16, 16), (14, 14), (14, 5)]),
        .c: points([(16, 18), (18, 20), (18, 29), (16, 31), (14, 29), (14, 20)]),
        .d: points([(2, 32), (4, 30), (14, 30), (16, 32), (14, 34), (4, 34)]),
        .e: points([(2, 18), (4, 20), (4, 29), (2, 31), (0, 29), (0, 20)]),
        .f: points([(2, 3), (4, 5), (4, 14), (2, 16), (0, 14), (0, 5)]),
        .g: points([(2, 17), (4, 15), (14, 15), (16, 17), (14, 19), (4, 19)])
    ]
}
