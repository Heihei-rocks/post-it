import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var windows: [NoteWindow] = []
    var notes: [Note] = []

    let defaultColors: [(name: String, hex: String)] = [
        ("Classic Yellow", "#FFE66D"),
        ("Pink", "#FFB3C1"),
        ("Mint", "#B5EAD7"),
        ("Sky", "#A8DADC"),
        ("Lavender", "#C7B9E8"),
        ("Peach", "#FFC7A1"),
        ("Green", "#B8E6B0"),
        ("White", "#F5F5F5"),
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        setupStatusBar()
        loadNotes()

        if notes.isEmpty {
            let screen = NSScreen.main
            let sf = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            let defaultNote = Note(
                text: "# Welcome to Post-It\n\nClick to edit this note.\nPress Space or Enter to render markdown.\n\n- **bold**\n- *italic*\n- `code`\n- lists",
                colorHex: "#FFE66D",
                x: Double(sf.midX - 140),
                y: Double(sf.midY - 110),
                width: 280,
                height: 220
            )
            notes.append(defaultNote)
            persistNotes()
        }

        for note in notes {
            createWindow(for: note)
        }

        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        persistNotes()
    }

    // MARK: Status bar

    func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem?.button {
            btn.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "Post-It")
            btn.image?.isTemplate = true
        }

        let menu = NSMenu()

        let newItem = NSMenuItem(title: "New Note", action: #selector(newNote), keyEquivalent: "n")
        newItem.target = self
        menu.addItem(newItem)

        menu.addItem(NSMenuItem.separator())

        let colorMenu = NSMenu()
        colorMenu.addItem(NSMenuItem(title: "Default Colors", action: nil, keyEquivalent: ""))
        colorMenu.items.last?.isEnabled = false
        for (name, hex) in defaultColors {
            let item = NSMenuItem(title: name, action: #selector(setColor(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = hex
            let color = NSColor(hex: hex) ?? .systemYellow
            let swatch = NSImage(size: NSSize(width: 16, height: 16))
            swatch.lockFocus()
            color.setFill()
            NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 16, height: 16), xRadius: 4, yRadius: 4).fill()
            swatch.unlockFocus()
            item.image = swatch
            colorMenu.addItem(item)
        }
        let colorSubItem = NSMenuItem()
        colorSubItem.submenu = colorMenu
        colorSubItem.title = "Note Color"
        menu.addItem(colorSubItem)

        let pickerItem = NSMenuItem(title: "Custom Color…", action: #selector(customColor), keyEquivalent: "")
        pickerItem.target = self
        menu.addItem(pickerItem)

        menu.addItem(NSMenuItem.separator())

        let imageItem = NSMenuItem(title: "Image Mode (PNG-style pinned note)", action: #selector(toggleImageMode), keyEquivalent: "i")
        imageItem.target = self
        imageItem.state = notes.first?.imageMode == true ? .on : .off
        menu.addItem(imageItem)

        let pinItem = NSMenuItem(title: "Keep on Top", action: #selector(togglePin), keyEquivalent: "t")
        pinItem.target = self
        pinItem.state = notes.first?.isPinned == true ? .on : .off
        menu.addItem(pinItem)

        menu.addItem(NSMenuItem.separator())

        let deleteItem = NSMenuItem(title: "Delete Note", action: #selector(deleteNote), keyEquivalent: "")
        deleteItem.target = self
        menu.addItem(deleteItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit Post-It", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    // MARK: Notes

    func loadNotes() {
        notes = NoteStore.load()
    }

    func persistNotes() {
        for w in windows {
            if let i = notes.firstIndex(where: { $0.id == w.note.id }) {
                notes[i] = w.note
            }
        }
        NoteStore.save(notes)
    }

    func createWindow(for note: Note) {
        let w = NoteWindow(note: note, appDelegate: self)
        windows.append(w)
        w.show()
    }

    @objc func newNote() {
        let note = Note(
            colorHex: "#FFE66D",
            x: 150 + Double(windows.count % 5) * 40,
            y: 150 + Double(windows.count % 5) * 40
        )
        notes.append(note)
        createWindow(for: note)
        persistNotes()
    }

    @objc func setColor(_ sender: NSMenuItem) {
        guard let hex = sender.representedObject as? String else { return }
        for w in windows {
            w.setColor(hex: hex)
        }
        persistNotes()
    }

    @objc func customColor() {
        let picker = NSColorPanel.shared
        picker.setTarget(self)
        picker.setAction(#selector(colorPicked(_:)))
        picker.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func colorPicked(_ sender: NSColorPanel) {
        let color = sender.color
        let hex = color.hex()
        for w in windows {
            w.setColor(hex: hex)
        }
        persistNotes()
    }

    @objc func toggleImageMode() {
        let newState = !(notes.first?.imageMode ?? false)
        for w in windows { w.setImageMode(newState) }
        if let item = statusItem?.menu?.items.first(where: { $0.title.hasPrefix("Image Mode") }) {
            item.state = newState ? .on : .off
        }
        persistNotes()
    }

    @objc func togglePin() {
        let newState = !(notes.first?.isPinned ?? true)
        for w in windows { w.setPinned(newState) }
        if let item = statusItem?.menu?.items.first(where: { $0.title == "Keep on Top" }) {
            item.state = newState ? .on : .off
        }
        persistNotes()
    }

    @objc func deleteNote() {
        guard !windows.isEmpty else { return }
        let w = windows.last!
        w.close()
        windows.removeAll { $0.note.id == w.note.id }
        notes.removeAll { $0.id == w.note.id }
        persistNotes()
    }

    @objc func quit() {
        persistNotes()
        NSApp.terminate(nil)
    }
}

// MARK: - NoteWindow

class NoteWindow: NSObject {
    var note: Note
    let appDelegate: AppDelegate
    let window: NSWindow
    let view: NoteView

    init(note: Note, appDelegate: AppDelegate) {
        self.note = note
        self.appDelegate = appDelegate
        self.window = NSWindow(
            contentRect: NSRect(x: note.x, y: note.y, width: note.width, height: note.height),
            styleMask: [.borderless, .resizable],
            backing: .buffered,
            defer: false
        )
        self.view = NoteView(note: note)
        super.init()

        window.contentView = view
        window.title = "Post-It"
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.level = note.isPinned ? .floating : .normal
        view.onTextEdited = { [weak self] in
            self?.note.text = self?.view.note.text ?? ""
            self?.persist()
        }

        window.makeKeyAndOrderFront(nil)
        window.level = note.isPinned ? .floating : .normal
    }

    func show() {
        window.orderFront(nil)
    }

    func setColor(hex: String) {
        note.colorHex = hex
        view.note = note
        view.needsDisplay = true
        if !view.isEditing {
            view.refresh()
        }
        appDelegate.persistNotes()
    }

    func setImageMode(_ on: Bool) {
        note.imageMode = on
        view.imageMode = on
        view.needsDisplay = true
        appDelegate.persistNotes()
    }

    func setPinned(_ on: Bool) {
        note.isPinned = on
        window.level = on ? .floating : .normal
        window.collectionBehavior = on ? [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary] : []
        if on { window.orderFront(nil) }
        appDelegate.persistNotes()
    }

    func persist() {
        note.text = view.note.text
        note.x = Double(window.frame.origin.x)
        note.y = Double(window.frame.origin.y)
        note.width = Double(window.frame.size.width)
        note.height = Double(window.frame.size.height)
        appDelegate.persistNotes()
    }

    func close() {
        persist()
        window.close()
    }
}
