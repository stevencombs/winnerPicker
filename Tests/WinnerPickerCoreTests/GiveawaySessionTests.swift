import XCTest
@testable import WinnerPickerCore

@MainActor
final class GiveawaySessionTests: XCTestCase {
    func testUserDefaultsRoundTripAndClear() throws {
        let suite = "winnerPicker.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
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
        XCTAssertEqual(loaded.entryText, "@Ada\nGrace")
        XCTAssertEqual(loaded.prizeNames, ["C64", "Amiga"])
        XCTAssertEqual(loaded.winnerCount, 3)
        XCTAssertEqual(loaded.lastDrawLog, log)

        store.clear()
        XCTAssertEqual(store.load(), GiveawaySession())
        XCTAssertNil(defaults.data(forKey: GiveawaySession.storageKey))
        defaults.removePersistentDomain(forName: suite)
    }

    func testCorruptDataLoadsAsAnEmptySession() throws {
        let suite = "winnerPicker.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defaults.set(Data("not json".utf8), forKey: GiveawaySession.storageKey)
        let store = SessionStore(userDefaults: defaults)
        XCTAssertEqual(store.load(), GiveawaySession())
        defaults.removePersistentDomain(forName: suite)
    }

    func testMissingKeysAndZeroWinnerCount() throws {
        let json = #"{"entryText":"Ada"}"#.data(using: .utf8)!
        let partial = try JSONDecoder().decode(GiveawaySession.self, from: json)
        XCTAssertEqual(partial.entryText, "Ada")
        XCTAssertEqual(partial.prizeNames, [])
        XCTAssertEqual(partial.winnerCount, 1)
        XCTAssertNil(partial.lastDrawLog)

        let zero = #"{"winnerCount":0,"prizeNames":["C64"]}"#.data(using: .utf8)!
        let clamped = try JSONDecoder().decode(GiveawaySession.self, from: zero)
        XCTAssertEqual(clamped.winnerCount, 1)
        XCTAssertEqual(clamped.prizeNames, ["C64"])
    }

    func testUpdatingFirstPrizeKeepsTheRest() {
        let session = GiveawaySession(entryText: "old", prizeNames: ["C64", "Amiga"], winnerCount: 3)
        let updated = session.updating(entryText: "Ada\nGrace", firstPrize: "PET", drawLog: nil)
        XCTAssertEqual(updated.entryText, "Ada\nGrace")
        XCTAssertEqual(updated.prizeNames, ["PET", "Amiga"])
        XCTAssertEqual(updated.winnerCount, 3)
        XCTAssertNil(updated.lastDrawLog)
    }

    func testClearingEntriesKeepsTheDrawLog() {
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
        XCTAssertEqual(cleared.entryText, "")
        XCTAssertEqual(cleared.prizeNames, [])
        XCTAssertEqual(cleared.winnerCount, 1)
        XCTAssertEqual(cleared.lastDrawLog, log)
    }
}
