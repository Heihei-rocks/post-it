import AppKit

/// Minimal markdown renderer: headings, bold, italic, inline code, unordered lists, paragraphs.
enum Markdown {
    static func render(_ source: String, color: NSColor, fontSize: CGFloat = 13) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 3
        paragraph.paragraphSpacing = 4

        let base = NSMutableAttributedString()
        let lines = source.components(separatedBy: "\n")
        var inList = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                if inList { paragraph.paragraphSpacing = 4; inList = false }
                continue
            }

            if trimmed.hasPrefix("### ") {
                appendHeading(to: base, text: String(trimmed.dropFirst(4)), level: 3, color: color, paragraph: paragraph)
                inList = false
                continue
            }
            if trimmed.hasPrefix("## ") {
                appendHeading(to: base, text: String(trimmed.dropFirst(3)), level: 2, color: color, paragraph: paragraph)
                inList = false
                continue
            }
            if trimmed.hasPrefix("# ") {
                appendHeading(to: base, text: String(trimmed.dropFirst(2)), level: 1, color: color, paragraph: paragraph)
                inList = false
                continue
            }

            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                let content = String(trimmed.dropFirst(2))
                let bullet = inline(content, color: color, fontSize: fontSize)
                let bulletPara = paragraph.mutableCopy() as? NSMutableParagraphStyle ?? paragraph
                bulletPara.headIndent = 14
                bulletPara.firstLineHeadIndent = -14
                let prefix = NSAttributedString(string: "• ", attributes: [
                    .font: NSFont.systemFont(ofSize: fontSize),
                    .foregroundColor: color
                ])
                base.append(prefix)
                base.append(bullet)
                base.append(NSAttributedString(string: "\n"))
                inList = true
                continue
            }

            if inList { inList = false; paragraph.paragraphSpacing = 4 }
            base.append(inline(trimmed, color: color, fontSize: fontSize))
            base.append(NSAttributedString(string: "\n"))
        }

        return base
    }

    private static func appendHeading(to base: NSMutableAttributedString, text: String, level: Int, color: NSColor, paragraph: NSParagraphStyle) {
        let sizes: [CGFloat] = [22, 17, 14]
        let size = sizes[min(level - 1, sizes.count - 1)]
        let p = NSMutableParagraphStyle()
        p.paragraphSpacingBefore = 6
        p.paragraphSpacing = 2
        let s = NSAttributedString(string: text + "\n", attributes: [
            .font: NSFont.boldSystemFont(ofSize: size),
            .foregroundColor: color,
            .paragraphStyle: p
        ])
        base.append(s)
    }

    /// Inline formatting: **bold**, *italic*, `code`
    private static func inline(_ text: String, color: NSColor, fontSize: CGFloat) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let font = NSFont.systemFont(ofSize: fontSize)
        let codeFont = NSFont.monospacedSystemFont(ofSize: fontSize - 1, weight: .regular)

        var i = 0
        let chars = Array(text)
        let n = chars.count

        while i < n {
            // bold
            if i + 1 < n && chars[i] == "*" && chars[i+1] == "*" {
                let end = findDouble(chars, start: i + 2, ch: "*")
                if let end {
                    let inner = String(chars[(i+2)..<end])
                    let seg = inline(inner, color: color, fontSize: fontSize)
                    let attrs = [NSAttributedString.Key.font: NSFont.boldSystemFont(ofSize: fontSize)]
                    let bolded = NSMutableAttributedString(attributedString: seg)
                    bolded.addAttributes(attrs, range: NSRange(location: 0, length: bolded.length))
                    result.append(bolded)
                    i = end + 2
                    continue
                }
            }
            // italic
            if chars[i] == "*" || chars[i] == "_" {
                let ch = chars[i]
                let end = findSingle(chars, start: i + 1, ch: ch)
                if let end {
                    let inner = String(chars[(i+1)..<end])
                    let seg = inline(inner, color: color, fontSize: fontSize)
                    let attrs = [NSAttributedString.Key.font: NSFontManager.shared.convert(NSFont.systemFont(ofSize: fontSize), toHaveTrait: NSFontTraitMask(rawValue: 4)) ?? NSFont.systemFont(ofSize: fontSize)]
                    let italic = NSMutableAttributedString(attributedString: seg)
                    italic.addAttributes(attrs, range: NSRange(location: 0, length: italic.length))
                    result.append(italic)
                    i = end + 1
                    continue
                }
            }
            // code
            if chars[i] == "`" {
                let end = chars[(i+1)...].firstIndex(of: "`").map { i + 1 + $0 }
                if let end {
                    let inner = String(chars[(i+1)..<end])
                    let code = NSAttributedString(string: inner, attributes: [
                        .font: codeFont,
                        .foregroundColor: color.darker(by: 0.25),
                        .backgroundColor: NSColor.black.withAlphaComponent(0.12)
                    ])
                    result.append(code)
                    i = end + 1
                    continue
                }
            }
            let remaining = String(chars[i...])
            let nextSpecial = remaining.range(of: "**|[*_`]", options: [.regularExpression])
            let chunk: String
            if let r = nextSpecial {
                chunk = String(remaining[remaining.startIndex..<r.lowerBound])
            } else {
                chunk = remaining
            }
            if !chunk.isEmpty {
                let s = NSAttributedString(string: chunk, attributes: [
                    .font: font,
                    .foregroundColor: color
                ])
                result.append(s)
            }
            i += chunk.count
            if i <= 0 { i = 1 }
        }
        return result
    }

    private static func findDouble(_ chars: [Character], start: Int, ch: Character) -> Int? {
        var j = start
        while j + 1 < chars.count {
            if chars[j] == ch && chars[j+1] == ch { return j }
            j += 1
        }
        return nil
    }

    private static func findSingle(_ chars: [Character], start: Int, ch: Character) -> Int? {
        var j = start
        while j < chars.count {
            if chars[j] == ch { return j }
            j += 1
        }
        return nil
    }
}

extension NSColor {
    func darker(by amount: CGFloat) -> NSColor {
        let c = usingColorSpace(.deviceRGB) ?? self
        return NSColor(
            red: max(0, c.redComponent - amount),
            green: max(0, c.greenComponent - amount),
            blue: max(0, c.blueComponent - amount),
            alpha: c.alphaComponent
        )
    }
}
