import Foundation

/// Cleaned Discord sign-up names. No SwiftUI, so the livestream setup screen
/// can call `EntrantList.parse` and show `cleaningSummary` / `duplicateSummary`.
public struct EntrantList: Equatable, Sendable {
    public let entries: [ParsedEntrant]
    public let blankLinesDropped: Int
    public let symbolOnlyLinesDropped: Int
    public let atSignsStripped: Int
    public let symbolsRemoved: Int

    public var uniqueNames: [String] {
        var seen = Set<String>()
        var names: [String] = []
        for entry in entries where seen.insert(entry.duplicateKey).inserted {
            names.append(entry.displayName)
        }
        return names
    }

    public var duplicateEntryCount: Int {
        entries.filter(\.isExtra).count
    }

    public var hasDuplicates: Bool {
        duplicateEntryCount > 0
    }

    public var needsCleaning: Bool {
        entries.contains(where: \.wasCleaned) || blankLinesDropped > 0 || symbolOnlyLinesDropped > 0
    }

    /// One sentence describing @ signs, emoji, symbols, and blank lines that were removed.
    public var cleaningSummary: String? {
        var parts: [String] = []
        let cleanedCount = entries.filter(\.wasCleaned).count
        if cleanedCount > 0 {
            parts.append("cleaned \(cleanedCount) \(cleanedCount == 1 ? "name" : "names")")
        }
        if atSignsStripped > 0 {
            parts.append("stripped \(atSignsStripped) @")
        }
        if symbolsRemoved > 0 {
            parts.append("removed \(symbolsRemoved) \(symbolsRemoved == 1 ? "symbol" : "symbols")")
        }
        if blankLinesDropped > 0 {
            parts.append("dropped \(blankLinesDropped) blank \(blankLinesDropped == 1 ? "line" : "lines")")
        }
        if symbolOnlyLinesDropped > 0 {
            let noun = symbolOnlyLinesDropped == 1 ? "line" : "lines"
            parts.append("dropped \(symbolOnlyLinesDropped) \(noun) with no name left")
        }
        guard !parts.isEmpty else { return nil }
        return Self.capitalize(Self.joinClauses(parts)) + "."
    }

    /// Up to three before → after pairs, for the setup screen.
    public var cleaningExamples: [CleaningExample] {
        entries.filter(\.wasCleaned).prefix(3).map {
            CleaningExample(from: $0.original, to: $0.displayName)
        }
    }

    /// Names that appear more than once after cleaning, in first-seen order.
    public var duplicateSummary: String? {
        let groups = duplicateGroups
        guard !groups.isEmpty else { return nil }
        let shown = groups.prefix(4).map { "\($0.name) (\($0.count))" }
        var text = "Duplicates: " + shown.joined(separator: ", ")
        if groups.count > 4 {
            text += ", and \(groups.count - 4) more"
        }
        text += ". Each person should only be entered once."
        return text
    }

    public var duplicateGroups: [(name: String, count: Int)] {
        var order: [String] = []
        var counts: [String: Int] = [:]
        var labels: [String: String] = [:]
        for entry in entries {
            if counts[entry.duplicateKey] == nil {
                order.append(entry.duplicateKey)
                labels[entry.duplicateKey] = entry.displayName
            }
            counts[entry.duplicateKey, default: 0] += 1
        }
        return order.compactMap { key in
            let count = counts[key] ?? 0
            guard count > 1, let name = labels[key] else { return nil }
            return (name: name, count: count)
        }
    }

    /// One cleaned name per line. The draw uses the first spelling of each person.
    public func editorText(droppingDuplicates: Bool) -> String {
        let names = droppingDuplicates ? uniqueNames : entries.map(\.displayName)
        return names.joined(separator: "\n")
    }

    public static func parse(_ text: String) -> EntrantList {
        var cleaned: [Token] = []
        var blankLinesDropped = 0
        var symbolOnlyLinesDropped = 0
        var atSignsStripped = 0
        var symbolsRemoved = 0

        for line in lines(in: text) {
            var fields = commaFields(in: line)
            if line.trimmingCharacters(in: .whitespaces).hasSuffix(","),
               fields.last?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
                fields.removeLast()
            }
            for field in fields {
                let trimmed = field.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    blankLinesDropped += 1
                    continue
                }
                let token = clean(trimmed)
                atSignsStripped += token.atSigns
                symbolsRemoved += token.symbols
                if let displayName = token.displayName {
                    cleaned.append(Token(
                        original: token.original,
                        displayName: displayName,
                        duplicateKey: duplicateKey(for: displayName),
                        wasCleaned: token.wasCleaned
                    ))
                } else {
                    symbolOnlyLinesDropped += 1
                }
            }
        }

        var counts: [String: Int] = [:]
        for token in cleaned {
            counts[token.duplicateKey, default: 0] += 1
        }
        var seen = Set<String>()
        let entries = cleaned.map { token in
            ParsedEntrant(
                original: token.original,
                displayName: token.displayName,
                duplicateKey: token.duplicateKey,
                isExtra: !seen.insert(token.duplicateKey).inserted,
                isRepeated: (counts[token.duplicateKey] ?? 0) > 1,
                wasCleaned: token.wasCleaned
            )
        }

        return EntrantList(
            entries: entries,
            blankLinesDropped: blankLinesDropped,
            symbolOnlyLinesDropped: symbolOnlyLinesDropped,
            atSignsStripped: atSignsStripped,
            symbolsRemoved: symbolsRemoved
        )
    }

    /// Case- and whitespace-insensitive identity. Apostrophes and dashes are folded so
    /// `O'Brien` and `O’Brien` are the same person.
    public static func duplicateKey(for displayName: String) -> String {
        var output = ""
        let folded = displayName.precomposedStringWithCanonicalMapping.lowercased()
        for character in folded {
            if character.isWhitespace { continue }
            switch character {
            case "'", "’", "‘", "ʼ":
                output.append("'")
            case "-", "‐", "‑", "–", "—", "−":
                output.append("-")
            default:
                output.append(character)
            }
        }
        return output
    }

    private struct Token {
        var original: String
        var displayName: String
        var duplicateKey: String
        var wasCleaned: Bool
    }

    private struct CleanResult {
        var original: String
        var displayName: String?
        var atSigns: Int
        var symbols: Int
        var wasCleaned: Bool
    }

    private static func clean(_ trimmed: String) -> CleanResult {
        let original = trimmed.precomposedStringWithCanonicalMapping
        let marked = stripLeadingMarkers(from: original)
        let atStripped = stripLeadingAts(from: marked.text)

        var kept = ""
        var atSigns = atStripped.ats
        var symbols = marked.symbols
        for character in atStripped.text {
            switch classify(character) {
            case .keep(let replacement):
                kept.append(replacement)
            case .space:
                kept.append(" ")
            case .at:
                atSigns += 1
            case .drop:
                symbols += 1
            }
        }

        var display = collapseWhitespace(kept).trimmingCharacters(in: .whitespacesAndNewlines)
        let trailingDots = display.reversed().prefix { $0 == "." }.count
        if trailingDots > 0, display.contains(where: { $0 != "." }) {
            display.removeLast(trailingDots)
            symbols += trailingDots
            display = display.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        while display.first == "." {
            display.removeFirst()
            symbols += 1
            display = display.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if !display.isEmpty, !display.contains(where: { $0.isLetter || $0.isNumber }) {
            symbols += display.count
            display = ""
        }

        let displayName = display.isEmpty ? nil : display
        let wasCleaned = displayName != original
        return CleanResult(
            original: original,
            displayName: displayName,
            atSigns: atSigns,
            symbols: symbols,
            wasCleaned: wasCleaned
        )
    }

    private enum Classified {
        case keep(Character)
        case space
        case at
        case drop
    }

    private static func classify(_ character: Character) -> Classified {
        if character.isLetter || character.isNumber {
            return .keep(character)
        }
        switch character {
        case "_", ".", "-", "'", "’":
            return .keep(character)
        case "‘", "ʼ":
            return .keep(character)
        case "‐", "‑", "–", "—", "−":
            return .keep(character)
        case "@", "＠":
            return .at
        default:
            if character.isWhitespace { return .space }
            return .drop
        }
    }

    private static func stripLeadingMarkers(from text: String) -> (text: String, symbols: Int) {
        var working = text
        var symbols = 0
        while true {
            if let match = leadingListMarker(in: working) {
                symbols += match.symbols
                working = match.rest
                continue
            }
            if let match = leadingBullet(in: working) {
                symbols += match.symbols
                working = match.rest
                continue
            }
            break
        }
        return (working, symbols)
    }

    private static func leadingListMarker(in text: String) -> (rest: String, symbols: Int)? {
        var index = text.startIndex
        var digits = 0
        while index < text.endIndex, digits < 4 {
            let character = text[index]
            guard character.isASCII, character.isNumber else { break }
            digits += 1
            index = text.index(after: index)
        }
        guard digits > 0, index < text.endIndex else { return nil }
        let separator = text[index]
        guard separator == "." || separator == ")" else { return nil }
        let afterSeparator = text.index(after: index)
        guard afterSeparator < text.endIndex, text[afterSeparator].isWhitespace else { return nil }
        var restIndex = afterSeparator
        while restIndex < text.endIndex, text[restIndex].isWhitespace {
            restIndex = text.index(after: restIndex)
        }
        return (String(text[restIndex...]), digits + 1)
    }

    private static let bulletCharacters: Set<Character> = ["•", "·", "›", "»", "«", ">", "*", "|", "▶", "►", "▸"]

    private static func leadingBullet(in text: String) -> (rest: String, symbols: Int)? {
        guard let first = text.first else { return nil }
        if bulletCharacters.contains(first) {
            var rest = text.dropFirst()
            while let next = rest.first, next.isWhitespace {
                rest = rest.dropFirst()
            }
            return (String(rest), 1)
        }
        if first == "-" || first == "–" || first == "—" {
            let afterDash = text.dropFirst()
            guard afterDash.first?.isWhitespace == true else { return nil }
            var rest = afterDash
            while let next = rest.first, next.isWhitespace {
                rest = rest.dropFirst()
            }
            return (String(rest), 1)
        }
        return nil
    }

    private static func stripLeadingAts(from text: String) -> (text: String, ats: Int) {
        var rest = Substring(text)
        var ats = 0
        while let first = rest.first {
            if first == "@" || first == "＠" {
                ats += 1
                rest = rest.dropFirst()
                continue
            }
            if ats > 0, first.isWhitespace {
                rest = rest.dropFirst()
                continue
            }
            break
        }
        return (String(rest), ats)
    }

    private static func collapseWhitespace(_ text: String) -> String {
        var result = ""
        var pendingSpace = false
        for character in text {
            if character.isWhitespace {
                pendingSpace = !result.isEmpty
            } else {
                if pendingSpace {
                    result.append(" ")
                }
                pendingSpace = false
                result.append(character)
            }
        }
        return result
    }

    private static func lines(in text: String) -> [String] {
        if text.isEmpty { return [] }
        var lines: [String] = []
        var current = ""
        for character in text {
            if character.isNewline {
                lines.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        lines.append(current)
        if text.last?.isNewline == true, lines.last?.isEmpty == true {
            lines.removeLast()
        }
        return lines
    }

    private static func commaFields(in line: String) -> [String] {
        var fields: [String] = []
        var current = ""
        for character in line {
            if character == "," {
                fields.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        fields.append(current)
        return fields
    }

    private static func joinClauses(_ parts: [String]) -> String {
        switch parts.count {
        case 0:
            return ""
        case 1:
            return parts[0]
        case 2:
            return "\(parts[0]) and \(parts[1])"
        default:
            let head = parts.dropLast().joined(separator: ", ")
            return "\(head), and \(parts[parts.count - 1])"
        }
    }

    private static func capitalize(_ sentence: String) -> String {
        guard let first = sentence.first else { return sentence }
        return first.uppercased() + sentence.dropFirst()
    }
}

public struct ParsedEntrant: Equatable, Sendable {
    public let original: String
    public let displayName: String
    public let duplicateKey: String
    /// True for the second and later spelling of the same person.
    public let isExtra: Bool
    /// True for every spelling when this person was pasted more than once.
    public let isRepeated: Bool
    public let wasCleaned: Bool

    public init(
        original: String,
        displayName: String,
        duplicateKey: String,
        isExtra: Bool,
        isRepeated: Bool,
        wasCleaned: Bool
    ) {
        self.original = original
        self.displayName = displayName
        self.duplicateKey = duplicateKey
        self.isExtra = isExtra
        self.isRepeated = isRepeated
        self.wasCleaned = wasCleaned
    }
}

public struct CleaningExample: Equatable, Sendable {
    public let from: String
    public let to: String

    public init(from: String, to: String) {
        self.from = from
        self.to = to
    }
}
