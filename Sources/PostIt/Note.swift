import AppKit
import Foundation

struct Note: Codable, Equatable {
    var id: UUID
    var text: String
    var colorHex: String
    var imageMode: Bool
    var isPinned: Bool
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    var color: NSColor { NSColor(hex: colorHex) ?? .systemYellow }
    var textColor: NSColor { color.darker(by: 0.55) }

    init(id: UUID = UUID(), text: String = "", colorHex: String = "#FFE66D",
         imageMode: Bool = false, isPinned: Bool = true,
         x: Double = 100, y: Double = 100, width: Double = 260, height: Double = 220) {
        self.id = id
        self.text = text
        self.colorHex = colorHex
        self.imageMode = imageMode
        self.isPinned = isPinned
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

enum NoteStore {
    static let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("PostIt/notes.json")

    static func load() -> [Note] {
        guard let data = try? Data(contentsOf: file),
              let notes = try? JSONDecoder().decode([Note].self, from: data) else {
            return []
        }
        return notes
    }

    static func save(_ notes: [Note]) {
        let dir = file.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(notes) {
            try? data.write(to: file)
        }
    }
}

extension NSColor {
    convenience init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.hasPrefix("#") { h.removeFirst() }
        if h.count == 3 {
            h = h.map { "\($0)\($0)" }.joined()
        }
        guard h.count == 6, let v = UInt32(h, radix: 16) else { return nil }
        let r = CGFloat((v >> 16) & 0xFF) / 255.0
        let g = CGFloat((v >> 8) & 0xFF) / 255.0
        let b = CGFloat(v & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }

    func hex() -> String {
        let c = usingColorSpace(.deviceRGB) ?? self
        let r = Int(round(c.redComponent * 255))
        let g = Int(round(c.greenComponent * 255))
        let b = Int(round(c.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
