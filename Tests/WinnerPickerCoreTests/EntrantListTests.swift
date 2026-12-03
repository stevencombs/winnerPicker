import Foundation
import Testing
@testable import WinnerPickerCore

struct EntrantListTests {
    @Test func testStripsLeadingAtSignsEmojiAndBlankLines() {
        let list = EntrantList.parse("@Ada 🎉\n\n★Grace★\n@@Alan\n＠Katherine")

        #expect(list.uniqueNames == ["Ada", "Grace", "Alan", "Katherine"])
        #expect(list.atSignsStripped == 1 + 2 + 1)
        #expect(list.symbolsRemoved == 1 + 2)
        #expect(list.blankLinesDropped == 1)
        #expect(list.symbolOnlyLinesDropped == 0)
        #expect(list.cleaningSummary == "Cleaned 4 names, stripped 4 @, removed 3 symbols, and dropped 1 blank line.")
        #expect(list.cleaningExamples == [
                CleaningExample(from: "@Ada 🎉", to: "Ada"),
                CleaningExample(from: "★Grace★", to: "Grace"),
                CleaningExample(from: "@@Alan", to: "Alan")
            ])
    }

    @Test func testKeepsHandlesAccentsAndOtherScripts() {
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

        #expect(list.uniqueNames == [
                "José",
                "François Müller",
                "pixel_pete",
                "sid.chip",
                "byte-bandit",
                "O'Brien",
                "山田太郎",
                "Мария",
                "C64_User-name.test"
            ])
        #expect(!(list.needsCleaning))
        #expect(list.cleaningSummary == nil)
        #expect(list.hasDuplicates)
        #expect(list.duplicateEntryCount == 1)
        #expect(list.duplicateSummary == "Duplicates: O'Brien (2). Each person should only be entered once.")
    }

    @Test func testDuplicatesAreCaseAndWhitespaceInsensitive() {
        let list = EntrantList.parse("Ada Lovelace\nada   lovelace\nAdaLovelace\nGrace")

        #expect(list.uniqueNames == ["Ada Lovelace", "Grace"])
        #expect(list.entries.map(\.isExtra) == [false, true, true, false])
        #expect(list.entries.map(\.isRepeated) == [true, true, true, false])
        #expect(list.duplicateGroups.map { $0.name } == ["Ada Lovelace"])
        #expect(list.duplicateGroups.map { $0.count } == [3])
        #expect(list.editorText(droppingDuplicates: true) == "Ada Lovelace\nGrace")
        #expect(list.editorText(droppingDuplicates: false) == "Ada Lovelace\nada lovelace\nAdaLovelace\nGrace")
    }

    @Test func testAccentDifferenceIsNotADuplicate() {
        let list = EntrantList.parse("Jose\nJosé")
        #expect(list.uniqueNames == ["Jose", "José"])
        #expect(!(list.hasDuplicates))
    }

    @Test func testPrecomposedAndCombiningAccentsMatch() {
        let list = EntrantList.parse("é\ne\u{0301}")
        #expect(list.uniqueNames == ["é"])
        #expect(list.duplicateEntryCount == 1)
        #expect(!(list.entries[0].wasCleaned))
    }

    @Test func testSplitsCommasAndNewlinesWithoutCountingATrailingComma() {
        let list = EntrantList.parse("Ada, Grace, Alan\nKatherine,")
        #expect(list.uniqueNames == ["Ada", "Grace", "Alan", "Katherine"])
        #expect(list.blankLinesDropped == 0)
        #expect(list.cleaningSummary == nil)
    }

    @Test func testInternalEmptyFieldIsABlankAndTrailingNewlineIsNot() {
        let list = EntrantList.parse("Ada,,Grace\n")
        #expect(list.uniqueNames == ["Ada", "Grace"])
        #expect(list.blankLinesDropped == 1)
        #expect(list.cleaningSummary == "Dropped 1 blank line.")
    }

    @Test func testStripsListMarkersQuotesAndBullets() {
        let list = EntrantList.parse("1. @PixelPete64\n> @ByteBandit\n- SID Chip\n* Ada")
        #expect(list.uniqueNames == ["PixelPete64", "ByteBandit", "SID Chip", "Ada"])
        #expect(list.atSignsStripped == 2)
    }

    @Test func testDoesNotStripAHyphenThatBelongsToTheHandle() {
        let list = EntrantList.parse("-bandit\nbyte-bandit")
        #expect(list.uniqueNames == ["-bandit", "byte-bandit"])
        #expect(!(list.needsCleaning))
    }

    @Test func testDropsSymbolOnlyLinesAndSentencePeriods() {
        let list = EntrantList.parse("★★★\nAda.\nDr. Smith\n...")
        #expect(list.uniqueNames == ["Ada", "Dr. Smith"])
        #expect(list.symbolOnlyLinesDropped == 2)
        #expect(list.entries[0].wasCleaned)
        #expect(!(list.entries[1].wasCleaned))
        #expect(list.cleaningSummary == "Cleaned 1 name, removed 7 symbols, and dropped 2 lines with no name left.")
    }

    @Test func testEmojiSequenceCountsAsOneSymbol() {
        let list = EntrantList.parse("👩‍💻Ada")
        #expect(list.uniqueNames == ["Ada"])
        #expect(list.symbolsRemoved == 1)
    }

    @Test func testCollapsesInternalWhitespace() {
        let list = EntrantList.parse("Ada\tLovelace")
        #expect(list.uniqueNames == ["Ada Lovelace"])
        #expect(list.entries[0].wasCleaned)
        #expect(list.cleaningSummary == "Cleaned 1 name.")
    }

    @Test func testEmptyPaste() {
        let list = EntrantList.parse("")
        #expect(list.entries.isEmpty)
        #expect(list.blankLinesDropped == 0)
        #expect(list.cleaningSummary == nil)
        #expect(list.duplicateSummary == nil)
        #expect(list.editorText(droppingDuplicates: true) == "")
    }

    @Test func testTidiedTextDoesNotNeedCleaningAgain() {
        let pasted = EntrantList.parse("@Ada 🎉\n\n★Grace★\n@ada")
        let tidied = EntrantList.parse(pasted.editorText(droppingDuplicates: false))
        #expect(!(tidied.needsCleaning))
        #expect(tidied.hasDuplicates)
        let unique = EntrantList.parse(pasted.editorText(droppingDuplicates: true))
        #expect(!(unique.needsCleaning))
        #expect(!(unique.hasDuplicates))
        #expect(unique.uniqueNames == ["Ada", "Grace"])
    }
}
