import XCTest
@testable import WinnerPickerCore

final class EntrantListTests: XCTestCase {
    func testStripsLeadingAtSignsEmojiAndBlankLines() {
        let list = EntrantList.parse("@Ada 🎉\n\n★Grace★\n@@Alan\n＠Katherine")

        XCTAssertEqual(list.uniqueNames, ["Ada", "Grace", "Alan", "Katherine"])
        XCTAssertEqual(list.atSignsStripped, 1 + 2 + 1)
        XCTAssertEqual(list.symbolsRemoved, 1 + 2)
        XCTAssertEqual(list.blankLinesDropped, 1)
        XCTAssertEqual(list.symbolOnlyLinesDropped, 0)
        XCTAssertEqual(
            list.cleaningSummary,
            "Cleaned 4 names, stripped 4 @, removed 3 symbols, and dropped 1 blank line."
        )
        XCTAssertEqual(
            list.cleaningExamples,
            [
                CleaningExample(from: "@Ada 🎉", to: "Ada"),
                CleaningExample(from: "★Grace★", to: "Grace"),
                CleaningExample(from: "@@Alan", to: "Alan")
            ]
        )
    }

    func testKeepsHandlesAccentsAndOtherScripts() {
        let text = """
        José
        François Müller
        pixel_pete
        sid.chip
        byte-bandit
        O'Brien
        O’Brien
        山田太郎
        Мария
        C64_User-name.test
        """
        let list = EntrantList.parse(text)

        XCTAssertEqual(
            list.uniqueNames,
            [
                "José",
                "François Müller",
                "pixel_pete",
                "sid.chip",
                "byte-bandit",
                "O'Brien",
                "山田太郎",
                "Мария",
                "C64_User-name.test"
            ]
        )
        XCTAssertFalse(list.needsCleaning)
        XCTAssertNil(list.cleaningSummary)
        XCTAssertTrue(list.hasDuplicates)
        XCTAssertEqual(list.duplicateEntryCount, 1)
        XCTAssertEqual(list.duplicateSummary, "Duplicates: O'Brien (2). Each person should only be entered once.")
    }

    func testDuplicatesAreCaseAndWhitespaceInsensitive() {
        let list = EntrantList.parse("Ada Lovelace\nada   lovelace\nAdaLovelace\nGrace")

        XCTAssertEqual(list.uniqueNames, ["Ada Lovelace", "Grace"])
        XCTAssertEqual(list.entries.map(\.isExtra), [false, true, true, false])
        XCTAssertEqual(list.entries.map(\.isRepeated), [true, true, true, false])
        XCTAssertEqual(list.duplicateGroups.map { $0.name }, ["Ada Lovelace"])
        XCTAssertEqual(list.duplicateGroups.map { $0.count }, [3])
        XCTAssertEqual(
            list.editorText(droppingDuplicates: true),
            "Ada Lovelace\nGrace"
        )
        XCTAssertEqual(
            list.editorText(droppingDuplicates: false),
            "Ada Lovelace\nada lovelace\nAdaLovelace\nGrace"
        )
    }

    func testAccentDifferenceIsNotADuplicate() {
        let list = EntrantList.parse("Jose\nJosé")
        XCTAssertEqual(list.uniqueNames, ["Jose", "José"])
        XCTAssertFalse(list.hasDuplicates)
    }

    func testPrecomposedAndCombiningAccentsMatch() {
        let list = EntrantList.parse("é\ne\u{0301}")
        XCTAssertEqual(list.uniqueNames, ["é"])
        XCTAssertEqual(list.duplicateEntryCount, 1)
        XCTAssertFalse(list.entries[0].wasCleaned)
    }

    func testSplitsCommasAndNewlinesWithoutCountingATrailingComma() {
        let list = EntrantList.parse("Ada, Grace, Alan\nKatherine,")
        XCTAssertEqual(list.uniqueNames, ["Ada", "Grace", "Alan", "Katherine"])
        XCTAssertEqual(list.blankLinesDropped, 0)
        XCTAssertNil(list.cleaningSummary)
    }

    func testInternalEmptyFieldIsABlankAndTrailingNewlineIsNot() {
        let list = EntrantList.parse("Ada,,Grace\n")
        XCTAssertEqual(list.uniqueNames, ["Ada", "Grace"])
        XCTAssertEqual(list.blankLinesDropped, 1)
        XCTAssertEqual(list.cleaningSummary, "Dropped 1 blank line.")
    }

    func testStripsListMarkersQuotesAndBullets() {
        let list = EntrantList.parse("1. @PixelPete64\n> @ByteBandit\n- SID Chip\n* Ada")
        XCTAssertEqual(list.uniqueNames, ["PixelPete64", "ByteBandit", "SID Chip", "Ada"])
        XCTAssertEqual(list.atSignsStripped, 2)
    }

    func testDoesNotStripAHyphenThatBelongsToTheHandle() {
        let list = EntrantList.parse("-bandit\nbyte-bandit")
        XCTAssertEqual(list.uniqueNames, ["-bandit", "byte-bandit"])
        XCTAssertFalse(list.needsCleaning)
    }

    func testDropsSymbolOnlyLinesAndSentencePeriods() {
        let list = EntrantList.parse("★★★\nAda.\nDr. Smith\n...")
        XCTAssertEqual(list.uniqueNames, ["Ada", "Dr. Smith"])
        XCTAssertEqual(list.symbolOnlyLinesDropped, 2)
        XCTAssertTrue(list.entries[0].wasCleaned)
        XCTAssertFalse(list.entries[1].wasCleaned)
        XCTAssertEqual(
            list.cleaningSummary,
            "Cleaned 1 name, removed 7 symbols, and dropped 2 lines with no name left."
        )
    }

    func testEmojiSequenceCountsAsOneSymbol() {
        let list = EntrantList.parse("👩‍💻Ada")
        XCTAssertEqual(list.uniqueNames, ["Ada"])
        XCTAssertEqual(list.symbolsRemoved, 1)
    }

    func testCollapsesInternalWhitespace() {
        let list = EntrantList.parse("Ada\tLovelace")
        XCTAssertEqual(list.uniqueNames, ["Ada Lovelace"])
        XCTAssertTrue(list.entries[0].wasCleaned)
        XCTAssertEqual(list.cleaningSummary, "Cleaned 1 name.")
    }

    func testEmptyPaste() {
        let list = EntrantList.parse("")
        XCTAssertTrue(list.entries.isEmpty)
        XCTAssertEqual(list.blankLinesDropped, 0)
        XCTAssertNil(list.cleaningSummary)
        XCTAssertNil(list.duplicateSummary)
        XCTAssertEqual(list.editorText(droppingDuplicates: true), "")
    }

    func testTidiedTextDoesNotNeedCleaningAgain() {
        let pasted = EntrantList.parse("@Ada 🎉\n\n★Grace★\n@ada")
        let tidied = EntrantList.parse(pasted.editorText(droppingDuplicates: false))
        XCTAssertFalse(tidied.needsCleaning)
        XCTAssertTrue(tidied.hasDuplicates)
        let unique = EntrantList.parse(pasted.editorText(droppingDuplicates: true))
        XCTAssertFalse(unique.needsCleaning)
        XCTAssertFalse(unique.hasDuplicates)
        XCTAssertEqual(unique.uniqueNames, ["Ada", "Grace"])
    }
}
