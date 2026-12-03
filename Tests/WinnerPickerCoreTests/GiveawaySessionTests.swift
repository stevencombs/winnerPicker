import Foundation
import Testing
@testable import WinnerPickerCore

@MainActor
struct GiveawaySessionTests {
    @Test func testUserDefaultsRoundTripAndClear() throws {
        let suite = "winnerPicker.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let store = SessionStore(userDefaults: defaults)

        var log = DrawLog()
        log.begin(at: Date(timeIntervalSince1970: 1_700_000_000), entrantCount: 4, prizeNames: ["C64"], duplicateEntryCount: 1)
        log.recordWinner("Ada")

        let session = GiveawaySession(
            entryText: "@Ada\nGrace",
            prizeNames: ["C64", "Amiga"],
            winnerCount: 3,
            lastDrawLog: log
        )
        store.save(session)

        let loaded = store.load()
        #expect(loaded.entryText == "@Ada\nGrace")
        #expect(loaded.prizeNames == ["C64", "Amiga"])
        #expect(loaded.winnerCount == 3)
        #expect(loaded.lastDrawLog == log)

        store.clear()
        #expect(store.load() == GiveawaySession())
        #expect(defaults.data(forKey: GiveawaySession.storageKey) == nil)
        defaults.removePersistentDomain(forName: suite)
    }

    @Test func testCorruptDataLoadsAsAnEmptySession() throws {
        let suite = "winnerPicker.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defaults.set(Data("not json".utf8), forKey: GiveawaySession.storageKey)
        let store = SessionStore(userDefaults: defaults)
        #expect(store.load() == GiveawaySession())
        defaults.removePersistentDomain(forName: suite)
    }

    @Test func testMissingKeysAndZeroWinnerCount() throws {
        let json = #"{"entryText":"Ada"}"#.data(using: .utf8)!
        let partial = try JSONDecoder().decode(GiveawaySession.self, from: json)
        #expect(partial.entryText == "Ada")
        #expect(partial.prizeNames == [])
        #expect(partial.winnerCount == 1)
        #expect(partial.lastDrawLog == nil)

        let zero = #"{"winnerCount":0,"prizeNames":["C64"]}"#.data(using: .utf8)!
        let clamped = try JSONDecoder().decode(GiveawaySession.self, from: zero)
        #expect(clamped.winnerCount == 1)
        #expect(clamped.prizeNames == ["C64"])
    }

    @Test func testUpdatingFirstPrizeKeepsTheRest() {
        let session = GiveawaySession(entryText: "old", prizeNames: ["C64", "Amiga"], winnerCount: 3)
        let updated = session.updating(entryText: "Ada\nGrace", firstPrize: "PET", drawLog: nil)
        #expect(updated.entryText == "Ada\nGrace")
        #expect(updated.prizeNames == ["PET", "Amiga"])
        #expect(updated.winnerCount == 3)
        #expect(updated.lastDrawLog == nil)
    }

    @Test func testClearingEntriesKeepsTheDrawLog() {
        var log = DrawLog()
        log.begin(at: Date(timeIntervalSince1970: 10), entrantCount: 2, prizeNames: ["C64"])
        log.recordWinner("Ada")
        let session = GiveawaySession(
            entryText: "Ada",
            prizeNames: ["C64"],
            winnerCount: 4,
            lastDrawLog: log
        )
        let cleared = session.clearingEntries()
        #expect(cleared.entryText == "")
        #expect(cleared.prizeNames == [])
        #expect(cleared.winnerCount == 1)
        #expect(cleared.lastDrawLog == log)
    }
}
