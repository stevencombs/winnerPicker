import XCTest
@testable import WinnerPickerCore

final class DrawLogTests: XCTestCase {
    private let utc = TimeZone(secondsFromGMT: 0)!

    private func sampleDate() -> Date {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = utc
        components.year = 2026
        components.month = 12
        components.day = 2
        components.hour = 22
        components.minute = 15
        components.second = 0
        return components.date!
    }

    func testMarkdownRecordsPrizeWinnerNoShowAndEntrantCount() {
        var log = DrawLog()
        log.begin(
            at: sampleDate(),
            entrantCount: 42,
            prizeNames: ["Mystery Retro Box"],
            duplicateEntryCount: 2
        )
        log.recordNoShow("PixelPete64")
        log.recordWinner("SIDChipSally")

        XCTAssertEqual(
            log.markdown(timeZone: utc),
            """
            # winnerPicker draw

            - When: 2026-12-02 22:15 Z
            - Entrants: 42
            - Duplicate entries seen: 2

            ## Mystery Retro Box

            - No-show: `PixelPete64`
            - Winner: `SIDChipSally`

            """
        )
        XCTAssertEqual(log.suggestedFileName(timeZone: utc), "winnerPicker-2026-12-02-2215.md")
        XCTAssertFalse(log.suggestedFileName(timeZone: utc).contains("/"))
        XCTAssertFalse(log.suggestedFileName(timeZone: utc).contains("Users"))
    }

    func testMultiplePrizesAndUntitledHeadings() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 8, prizeNames: ["", "Amiga"])
        log.recordWinner("Ada", prizeIndex: 0)
        log.recordNoShow("Grace", prizeIndex: 1)
        log.recordWinner("Alan", prizeIndex: 1)

        let markdown = log.markdown(timeZone: utc)
        XCTAssertTrue(markdown.contains("## Prize 1\n"))
        XCTAssertTrue(markdown.contains("- Winner: `Ada`"))
        XCTAssertTrue(markdown.contains("## Amiga\n"))
        XCTAssertTrue(markdown.contains("- No-show: `Grace`"))
        XCTAssertTrue(markdown.contains("- Winner: `Alan`"))
        XCTAssertFalse(markdown.contains("## Prize\n"))
    }

    func testPrizeHeadingFlattensNewlines() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 1, prizeNames: ["Mystery\nBox"])
        log.recordWinner("Ada")
        let markdown = log.markdown(timeZone: utc)
        XCTAssertTrue(markdown.contains("## Mystery Box\n"))
        XCTAssertFalse(markdown.contains("## Mystery\n"))
    }

    func testEmptyPrizeListStillHasAHeading() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 1, prizeNames: [])
        log.recordWinner("Ada")
        XCTAssertTrue(log.markdown(timeZone: utc).contains("## Prize\n"))
        XCTAssertTrue(log.canExport)
    }

    func testNoShowsNoneWhenEveryoneClaimed() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 3, prizeNames: ["Badge"])
        log.recordWinner("Ada")
        XCTAssertTrue(log.markdown(timeZone: utc).contains("- No-shows: none"))
        XCTAssertTrue(log.canExport)
    }

    func testRedrawClearsTheReplacedWinner() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 3, prizeNames: ["Badge"])
        log.recordWinner("Ada")
        log.recordNoShow("Ada")
        log.recordWinner("Grace")
        XCTAssertEqual(log.prizes[0].noShows, ["Ada"])
        XCTAssertEqual(log.prizes[0].winner, "Grace")
    }

    func testSuggestedNameUsesTheRequestedTimeZone() {
        var log = DrawLog()
        log.begin(
            at: sampleDate(),
            entrantCount: 1,
            prizeNames: ["Badge"]
        )
        let eastern = TimeZone(secondsFromGMT: -5 * 60 * 60)!
        XCTAssertEqual(log.suggestedFileName(timeZone: eastern), "winnerPicker-2026-12-02-1715.md")
        XCTAssertEqual(
            DrawLog.timestamp(sampleDate(), timeZone: eastern),
            "2026-12-02 17:15 -0500"
        )
    }

    func testLogsDirectoryIsCreatedInsideTheGivenDocumentsFolder() throws {
        let fileManager = FileManager()
        let root = fileManager.temporaryDirectory
            .appendingPathComponent("winnerPicker-tests-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: root) }

        let logs = try DrawLogLocation.makeLogsDirectory(in: root, fileManager: fileManager)
        XCTAssertEqual(logs.lastPathComponent, "winnerPicker Logs")
        XCTAssertEqual(DrawLogLocation.folderName, "winnerPicker Logs")
        XCTAssertTrue(fileManager.fileExists(atPath: logs.path))
        XCTAssertTrue(logs.standardizedFileURL.path.hasPrefix(root.standardizedFileURL.path))
    }
}
