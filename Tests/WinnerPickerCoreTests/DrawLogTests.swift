import Foundation
import Testing
@testable import WinnerPickerCore

struct DrawLogTests {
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

    @Test func testMarkdownRecordsPrizeWinnerNoShowAndEntrantCount() {
        var log = DrawLog()
        log.begin(
            at: sampleDate(),
            entrantCount: 42,
            prizeNames: ["Mystery Retro Box"],
            duplicateEntryCount: 2
        )
        log.recordNoShow("PixelPete64")
        log.recordWinner("SIDChipSally")

        #expect(log.markdown(timeZone: utc) == """
            # winnerPicker draw

            - When: 2026-12-02 22:15 Z
            - Entrants: 42
            - Duplicate entries seen: 2

            ## Mystery Retro Box

            - No-show: `PixelPete64`
            - Winner: `SIDChipSally`

            """)
        #expect(log.suggestedFileName(timeZone: utc) == "winnerPicker-2026-12-02-2215.md")
        #expect(!(log.suggestedFileName(timeZone: utc).contains("/")))
        #expect(!(log.suggestedFileName(timeZone: utc).contains("Users")))
    }

    @Test func testMultiplePrizesAndUntitledHeadings() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 8, prizeNames: ["", "Amiga"])
        log.recordWinner("Ada", prizeIndex: 0)
        log.recordNoShow("Grace", prizeIndex: 1)
        log.recordWinner("Alan", prizeIndex: 1)

        let markdown = log.markdown(timeZone: utc)
        #expect(markdown.contains("## Prize 1\n"))
        #expect(markdown.contains("- Winner: `Ada`"))
        #expect(markdown.contains("## Amiga\n"))
        #expect(markdown.contains("- No-show: `Grace`"))
        #expect(markdown.contains("- Winner: `Alan`"))
        #expect(!(markdown.contains("## Prize\n")))
    }

    @Test func testPrizeHeadingFlattensNewlines() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 1, prizeNames: ["Mystery\nBox"])
        log.recordWinner("Ada")
        let markdown = log.markdown(timeZone: utc)
        #expect(markdown.contains("## Mystery Box\n"))
        #expect(!(markdown.contains("## Mystery\n")))
    }

    @Test func testEmptyPrizeListStillHasAHeading() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 1, prizeNames: [])
        log.recordWinner("Ada")
        #expect(log.markdown(timeZone: utc).contains("## Prize\n"))
        #expect(log.canExport)
    }

    @Test func testNoShowsNoneWhenEveryoneClaimed() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 3, prizeNames: ["Badge"])
        log.recordWinner("Ada")
        #expect(log.markdown(timeZone: utc).contains("- No-shows: none"))
        #expect(log.canExport)
    }

    @Test func testRedrawClearsTheReplacedWinner() {
        var log = DrawLog()
        log.begin(at: sampleDate(), entrantCount: 3, prizeNames: ["Badge"])
        log.recordWinner("Ada")
        log.recordNoShow("Ada")
        log.recordWinner("Grace")
        #expect(log.prizes[0].noShows == ["Ada"])
        #expect(log.prizes[0].winner == "Grace")
    }

    @Test func testSuggestedNameUsesTheRequestedTimeZone() {
        var log = DrawLog()
        log.begin(
            at: sampleDate(),
            entrantCount: 1,
            prizeNames: ["Badge"]
        )
        let eastern = TimeZone(secondsFromGMT: -5 * 60 * 60)!
        #expect(log.suggestedFileName(timeZone: eastern) == "winnerPicker-2026-12-02-1715.md")
        #expect(DrawLog.timestamp(sampleDate(), timeZone: eastern) == "2026-12-02 17:15 -0500")
    }

    @Test func testLogsDirectoryIsCreatedInsideTheGivenDocumentsFolder() throws {
        let fileManager = FileManager()
        let root = fileManager.temporaryDirectory
            .appendingPathComponent("winnerPicker-tests-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: root) }

        let logs = try DrawLogLocation.makeLogsDirectory(in: root, fileManager: fileManager)
        #expect(logs.lastPathComponent == "winnerPicker Logs")
        #expect(DrawLogLocation.folderName == "winnerPicker Logs")
        #expect(fileManager.fileExists(atPath: logs.path))
        #expect(logs.standardizedFileURL.path.hasPrefix(root.standardizedFileURL.path))
    }
}
