import AppKit

/// The post-it note view. Draws either a solid rectangle (default) or a
/// PNG-style post-it with transparent background + pushpin (image mode).
/// Uses a single NSTextView that toggles between raw edit mode and rendered markdown.
class NoteView: NSView {
    var note: Note
    var imageMode: Bool { didSet { needsDisplay = true } }
    var isEditing: Bool = false { didSet { needsDisplay = true } }
    var onTextEdited: (() -> Void)?

    private let titleBarHeight: CGFloat = 26
    private var dragStart: NSPoint?
    private var dragOrigin: NSPoint?

    private let textView: EditableTextView

    init(note: Note) {
        self.note = note
        self.imageMode = note.imageMode
        self.textView = EditableTextView()
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = .clear

        textView.isEditable = false
        textView.isSelectable = false
        textView.isRichText = true
        textView.font = NSFont.systemFont(ofSize: 13)
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.backgroundColor = .clear
        textView.drawsBackground = false
        textView.textColor = note.textColor
        textView.delegate = self

        addSubview(textView)
        setRendered(Markdown.render(note.text, color: note.textColor))
        updateLayout()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }
    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        updateLayout()
    }

    private func updateLayout() {
        let pad: CGFloat = imageMode ? 30 : 6
        let bodyRect = NSRect(x: 0, y: titleBarHeight, width: bounds.width, height: max(0, bounds.height - titleBarHeight))
        textView.frame = bodyRect.insetBy(dx: pad, dy: pad)
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let y = point.y

        // Title bar area: start a window drag (only when not editing)
        if y < titleBarHeight && !isEditing {
            dragStart = NSEvent.mouseLocation
            dragOrigin = window?.frame.origin
            return
        }

        // Body area: enter edit mode
        if !isEditing {
            enterEditMode()
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let dragStart, let dragOrigin, let window else { return }
        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - dragStart.x
        let dy = mouse.y - dragStart.y
        var newOrigin = dragOrigin
        newOrigin.x += dx
        newOrigin.y += dy
        window.setFrameOrigin(newOrigin)
    }

    override func mouseUp(with event: NSEvent) {
        dragStart = nil
        dragOrigin = nil
    }

    private func enterEditMode() {
        isEditing = true
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = false
        textView.font = NSFont.systemFont(ofSize: 13)
        textView.textColor = note.textColor
        textView.string = note.text
        // Place cursor at end
        let end = textView.string.count
        let range = NSRange(location: end, length: 0)
        textView.selectedRange = range
        let w = window
        w?.makeKeyAndOrderFront(nil)
        w?.makeFirstResponder(textView)
    }

    func exitEditMode() {
        note.text = textView.string
        isEditing = false
        textView.isEditable = false
        textView.isSelectable = false
        textView.isRichText = true
        setRendered(Markdown.render(note.text, color: note.textColor))
        onTextEdited?()
    }

    private func setRendered(_ attributed: NSAttributedString) {
        textView.textStorage?.setAttributedString(attributed)
        textView.needsDisplay = true
    }

    func refresh() {
        if isEditing {
            textView.string = note.text
        } else {
            setRendered(Markdown.render(note.text, color: note.textColor))
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if imageMode {
            drawImageModePostIt(bounds)
        } else {
            drawSolidPostIt(bounds)
        }
    }

    private func drawSolidPostIt(_ r: NSRect) {
        let bodyPath = NSBezierPath(roundedRect: r, xRadius: 8, yRadius: 8)
        note.color.setFill()
        bodyPath.fill()

        let titleRect = NSRect(x: r.minX, y: r.minY, width: r.width, height: titleBarHeight)
        let titlePath = NSBezierPath(roundedRect: titleRect, xRadius: 8, yRadius: 8)
        let clipPath = NSBezierPath()
        clipPath.move(to: NSPoint(x: titleRect.minX, y: titleRect.maxY))
        clipPath.line(to: NSPoint(x: titleRect.maxX, y: titleRect.maxY))
        clipPath.line(to: NSPoint(x: titleRect.maxX, y: titleRect.minY + 4))
        clipPath.line(to: NSPoint(x: titleRect.minX, y: titleRect.minY + 4))
        clipPath.close()
        NSGraphicsContext.saveGraphicsState()
        clipPath.addClip()
        note.color.darker(by: 0.12).setFill()
        titlePath.fill()
        NSGraphicsContext.restoreGraphicsState()

        let linePath = NSBezierPath()
        linePath.move(to: NSPoint(x: r.minX + 1, y: titleBarHeight))
        linePath.line(to: NSPoint(x: r.maxX - 1, y: titleBarHeight))
        NSColor.black.withAlphaComponent(0.12).setStroke()
        linePath.lineWidth = 1
        linePath.stroke()
    }

    private func drawImageModePostIt(_ r: NSRect) {
        let bodyRect = r.insetBy(dx: 3, dy: 3)
        let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: 10, yRadius: 10)

        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
        shadow.shadowBlurRadius = 10
        shadow.shadowOffset = NSSize(width: 0, height: -3)
        shadow.set()

        note.color.setFill()
        bodyPath.fill()
        NSShadow().set()

        let grad = NSGradient(colors: [
            NSColor.white.withAlphaComponent(0.18),
            NSColor.white.withAlphaComponent(0.0)
        ])
        grad?.draw(in: bodyPath, angle: -90)

        let titleRect = NSRect(x: bodyRect.minX, y: bodyRect.minY, width: bodyRect.width, height: titleBarHeight)
        let clipPath = NSBezierPath()
        clipPath.move(to: NSPoint(x: titleRect.minX, y: titleRect.maxY))
        clipPath.line(to: NSPoint(x: titleRect.maxX, y: titleRect.maxY))
        clipPath.line(to: NSPoint(x: titleRect.maxX, y: titleRect.minY + 4))
        clipPath.line(to: NSPoint(x: titleRect.minX, y: titleRect.minY + 4))
        clipPath.close()
        NSGraphicsContext.saveGraphicsState()
        clipPath.addClip()
        note.color.darker(by: 0.12).setFill()
        titleRect.fill()
        NSGraphicsContext.restoreGraphicsState()

        let pinCenter = NSPoint(x: r.midX, y: r.minY + 12)
        let pinR: CGFloat = 7
        let pinShadow = NSBezierPath(ovalIn: NSRect(x: pinCenter.x - pinR, y: pinCenter.y - pinR + 1.5, width: pinR * 2, height: pinR * 2))
        NSColor.black.withAlphaComponent(0.3).setFill()
        pinShadow.fill()
        let pinGrad = NSGradient(colors: [
            NSColor(calibratedRed: 0.95, green: 0.25, blue: 0.25, alpha: 1),
            NSColor(calibratedRed: 0.6, green: 0.08, blue: 0.08, alpha: 1)
        ])
        pinGrad?.draw(in: NSBezierPath(ovalIn: NSRect(x: pinCenter.x - pinR, y: pinCenter.y - pinR, width: pinR * 2, height: pinR * 2)), angle: -90)
        NSColor.white.withAlphaComponent(0.6).setFill()
        NSBezierPath(ovalIn: NSRect(x: pinCenter.x - 3.5, y: pinCenter.y - 4.5, width: 4, height: 2.5)).fill()
    }
}

class EditableTextView: NSTextView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        // When not editing, let clicks pass through to the NoteView
        if !isEditable { return nil }
        return super.hitTest(point)
    }

    override func mouseDown(with event: NSEvent) {
        // When editing, consume the event so the NoteView doesn't re-trigger
        super.mouseDown(with: event)
    }

    override func keyDown(with event: NSEvent) {
        if let chars = event.charactersIgnoringModifiers, chars == " " || chars == "\n" || chars == "\r" {
            // Space or Enter commits the edit and renders the markdown
            if let noteView = superview as? NoteView {
                noteView.exitEditMode()
            }
            return
        }
        super.keyDown(with: event)
    }
}

extension NoteView: NSTextViewDelegate {
    func textDidChange(_ notification: Notification) {
        if isEditing {
            note.text = textView.string
        }
    }
}
