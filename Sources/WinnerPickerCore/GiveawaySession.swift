import Foundation

/// Last setup Steven had open: the pasted list, prize names, and how many winners.
/// `winnerCount` is 1 on the single-draw screen. The livestream setup screen already
/// has a 1...10 control and can read and write the same value.
public struct GiveawaySession: Codable, Equatable, Sendable {
    public var entryText: String
    public var prizeNames: [String]
    public var winnerCount: Int
    /// The draw that was in progress or just finished, so Save log still works after a relaunch.
    public var lastDrawLog: DrawLog?

    public static let storageKey = "winnerPicker.session.v1"

    public init(
        entryText: String = "",
        prizeNames: [String] = [],
        winnerCount: Int = 1,
        lastDrawLog: DrawLog? = nil
    ) {
        self.entryText = entryText
        self.prizeNames = prizeNames
        self.winnerCount = max(1, winnerCount)
        self.lastDrawLog = lastDrawLog
    }

    private enum CodingKeys: String, CodingKey {
        case entryText
        case prizeNames
        case winnerCount
        case lastDrawLog
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let entryText = try container.decodeIfPresent(String.self, forKey: .entryText) ?? ""
        let prizeNames = try container.decodeIfPresent([String].self, forKey: .prizeNames) ?? []
        let winnerCount = try container.decodeIfPresent(Int.self, forKey: .winnerCount) ?? 1
        let lastDrawLog = try container.decodeIfPresent(DrawLog.self, forKey: .lastDrawLog)
        self.init(
            entryText: entryText,
            prizeNames: prizeNames,
            winnerCount: winnerCount,
            lastDrawLog: lastDrawLog
        )
    }

    /// The single-draw screen edits the first prize and leaves any later prizes in place.
    public func updating(entryText: String, firstPrize: String, drawLog: DrawLog?) -> GiveawaySession {
        var prizes = prizeNames
        if prizes.isEmpty {
            prizes = firstPrize.isEmpty ? [] : [firstPrize]
        } else {
            prizes[0] = firstPrize
        }
        return GiveawaySession(
            entryText: entryText,
            prizeNames: prizes,
            winnerCount: winnerCount,
            lastDrawLog: drawLog
        )
    }

    /// Clears the pasted list and prizes. The draw log stays so it can still be saved.
    public func clearingEntries() -> GiveawaySession {
        GiveawaySession(lastDrawLog: lastDrawLog)
    }
}

/// UserDefaults-backed session. Pass another `UserDefaults` suite from tests.
/// Main-actor only: `UserDefaults.standard` stays on the same actor as the window.
@MainActor
public struct SessionStore {
    private let read: () -> Data?
    private let write: (Data?) -> Void

    public init(userDefaults: UserDefaults = .standard, key: String = GiveawaySession.storageKey) {
        self.read = { userDefaults.data(forKey: key) }
        self.write = { data in
            if let data {
                userDefaults.set(data, forKey: key)
            } else {
                userDefaults.removeObject(forKey: key)
            }
        }
    }

    public func load() -> GiveawaySession {
        guard let data = read() else { return GiveawaySession() }
        guard let session = try? JSONDecoder().decode(GiveawaySession.self, from: data) else {
            return GiveawaySession()
        }
        return session
    }

    public func save(_ session: GiveawaySession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        write(data)
    }

    public func clear() {
        write(nil)
    }
}
