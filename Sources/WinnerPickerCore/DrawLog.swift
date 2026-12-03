import Foundation

/// Fairness record for one giveaway: when it was drawn, the prizes, who won,
/// and who was drawn and then replaced because they did not claim.
public struct DrawLog: Codable, Equatable, Sendable {
    public struct PrizeResult: Codable, Equatable, Sendable {
        public var prize: String
        public var noShows: [String]
        public var winner: String?

        public init(prize: String, noShows: [String] = [], winner: String? = nil) {
            self.prize = prize
            self.noShows = noShows
            self.winner = winner
        }
    }

    public var drawnAt: Date
    public var entrantCount: Int
    public var duplicateEntryCount: Int
    public var prizes: [PrizeResult]
    public var hasStarted: Bool

    public init(
        drawnAt: Date = .now,
        entrantCount: Int = 0,
        duplicateEntryCount: Int = 0,
        prizes: [PrizeResult] = [],
        hasStarted: Bool = false
    ) {
        self.drawnAt = drawnAt
        self.entrantCount = entrantCount
        self.duplicateEntryCount = duplicateEntryCount
        self.prizes = prizes
        self.hasStarted = hasStarted
    }

    public var canExport: Bool {
        hasStarted && prizes.contains { $0.winner != nil || !$0.noShows.isEmpty }
    }

    /// Starts a new record. `prizeNames` is the on-air prize list; an empty list still
    /// produces one untitled prize so a single-winner draw has a heading.
    public mutating func begin(
        at date: Date = .now,
        entrantCount: Int,
        prizeNames: [String],
        duplicateEntryCount: Int = 0
    ) {
        drawnAt = date
        self.entrantCount = max(0, entrantCount)
        self.duplicateEntryCount = max(0, duplicateEntryCount)
        let names = prizeNames.isEmpty ? [""] : prizeNames
        prizes = names.map { PrizeResult(prize: $0) }
        hasStarted = true
    }

    /// The person on screen did not claim. Call this before drawing their replacement.
    public mutating func recordNoShow(_ name: String, prizeIndex: Int = 0) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        ensurePrize(at: prizeIndex)
        prizes[prizeIndex].noShows.append(trimmed)
        if prizes[prizeIndex].winner == trimmed {
            prizes[prizeIndex].winner = nil
        }
    }

    public mutating func recordWinner(_ name: String, prizeIndex: Int = 0) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        ensurePrize(at: prizeIndex)
        prizes[prizeIndex].winner = trimmed
    }

    public func markdown(timeZone: TimeZone = .current) -> String {
        var lines: [String] = []
        lines.append("# winnerPicker draw")
        lines.append("")
        lines.append("- When: \(Self.timestamp(drawnAt, timeZone: timeZone))")
        lines.append("- Entrants: \(entrantCount)")
        lines.append("- Duplicate entries seen: \(duplicateEntryCount)")
        lines.append("")
        for (index, prize) in prizes.enumerated() {
            lines.append("## \(heading(for: prize.prize, index: index, total: prizes.count))")
            lines.append("")
            if prize.noShows.isEmpty {
                lines.append("- No-shows: none")
            } else {
                for name in prize.noShows {
                    lines.append("- No-show: \(Self.code(name))")
                }
            }
            if let winner = prize.winner {
                lines.append("- Winner: \(Self.code(winner))")
            } else {
                lines.append("- Winner: not recorded")
            }
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    /// `winnerPicker-2026-12-02-2215.md`. Not a path.
    public func suggestedFileName(timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return "winnerPicker-\(formatter.string(from: drawnAt)).md"
    }

    public static func timestamp(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm XXXX"
        return formatter.string(from: date)
    }

    private func heading(for prize: String, index: Int, total: Int) -> String {
        let trimmed = prize
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if total <= 1 { return "Prize" }
        return "Prize \(index + 1)"
    }

    private mutating func ensurePrize(at index: Int) {
        let slot = max(0, index)
        if !hasStarted {
            begin(entrantCount: entrantCount, prizeNames: [])
        }
        while prizes.count <= slot {
            prizes.append(PrizeResult(prize: ""))
        }
    }

    private static func code(_ name: String) -> String {
        let safe = name.replacingOccurrences(of: "`", with: "'")
        return "`\(safe)`"
    }
}

public enum DrawLogError: Error, Equatable {
    case documentsFolderUnavailable
}

/// `~/Documents/winnerPicker Logs`, created the first time a log is saved.
/// The Documents directory comes from `FileManager`, not a machine-specific path.
public enum DrawLogLocation {
    public static let folderName = "winnerPicker Logs"

    public static func makeLogsDirectory(in documentsDirectory: URL, fileManager: FileManager) throws -> URL {
        let folder = documentsDirectory.appendingPathComponent(folderName, isDirectory: true)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    @MainActor
    public static func defaultLogsDirectory() throws -> URL {
        let fileManager = FileManager.default
        guard let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw DrawLogError.documentsFolderUnavailable
        }
        return try makeLogsDirectory(in: documents, fileManager: fileManager)
    }
}
