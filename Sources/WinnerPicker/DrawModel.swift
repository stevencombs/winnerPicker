import Foundation
import WinnerPickerCore

enum AppScreen: Equatable {
    case entry
    case fanfare
}

@MainActor
@Observable
final class DrawModel {
    var rawInput = "" {
        didSet { persistSession() }
    }

    var prizeName = "" {
        didSet { persistSession() }
    }

    var screen: AppScreen = .entry
    var shuffledNames: [String] = []
    var winner = ""
    var drawGeneration = 0
    var showEmptyAlert = false
    var showPoolAlert = false

    private(set) var drawLog = DrawLog()
    private var rememberedPrizeNames: [String] = []
    private var rememberedWinnerCount = 1
    private var persistSuspended = false
    private let sessionStore: SessionStore

    init(sessionStore: SessionStore = SessionStore()) {
        self.sessionStore = sessionStore
        let session = sessionStore.load()
        persistSuspended = true
        rawInput = session.entryText
        prizeName = session.prizeNames.first ?? ""
        rememberedPrizeNames = session.prizeNames
        rememberedWinnerCount = session.winnerCount
        if let log = session.lastDrawLog {
            drawLog = log
        }
        persistSuspended = false
    }

    var entrantList: EntrantList {
        EntrantList.parse(rawInput)
    }

    /// First spelling of each person. The wheel never contains the same person twice.
    var names: [String] {
        entrantList.uniqueNames
    }

    var canSaveDrawLog: Bool {
        drawLog.canExport
    }

    func tidyNames() {
        rawInput = entrantList.editorText(droppingDuplicates: false)
    }

    func removeDuplicates() {
        rawInput = entrantList.editorText(droppingDuplicates: true)
    }

    func clearSavedList() {
        let cleared = GiveawaySession(
            entryText: rawInput,
            prizeNames: rememberedPrizeNames,
            winnerCount: rememberedWinnerCount,
            lastDrawLog: drawLog.hasStarted ? drawLog : nil
        ).clearingEntries()
        persistSuspended = true
        rawInput = cleared.entryText
        prizeName = ""
        rememberedPrizeNames = cleared.prizeNames
        rememberedWinnerCount = cleared.winnerCount
        persistSuspended = false
        persistSession()
    }

    func pickWinner() {
        let list = entrantList
        let entries = list.uniqueNames
        guard !entries.isEmpty else {
            showEmptyAlert = true
            return
        }

        let isRedraw = screen == .fanfare && !winner.isEmpty
        var blocked = Set<String>()
        if isRedraw {
            let previous = drawLog.prizes.first?.noShows ?? []
            blocked = Set(previous.map { EntrantList.duplicateKey(for: $0) })
            blocked.insert(EntrantList.duplicateKey(for: winner))
        }
        let pool = entries.filter { !blocked.contains(EntrantList.duplicateKey(for: $0)) }
        guard !pool.isEmpty else {
            showPoolAlert = true
            return
        }

        if isRedraw {
            drawLog.recordNoShow(winner, prizeIndex: 0)
        } else {
            let prize = prizeName.trimmingCharacters(in: .whitespacesAndNewlines)
            drawLog.begin(
                entrantCount: entries.count,
                prizeNames: [prize],
                duplicateEntryCount: list.duplicateEntryCount
            )
        }

        shuffledNames = pool.shuffled()
        winner = shuffledNames[0]
        drawLog.recordWinner(winner, prizeIndex: 0)
        drawGeneration += 1
        screen = .fanfare
        persistSession()
    }

    func pickAgain() {
        pickWinner()
    }

    func startNewDrawing() {
        screen = .entry
        winner = ""
        shuffledNames = []
    }

    func saveDrawLog() {
        guard drawLog.canExport else { return }
        DrawLogSavePanel.present(log: drawLog)
    }

    private func persistSession() {
        guard !persistSuspended else { return }
        let session = GiveawaySession(
            prizeNames: rememberedPrizeNames,
            winnerCount: rememberedWinnerCount
        ).updating(
            entryText: rawInput,
            firstPrize: prizeName,
            drawLog: drawLog.hasStarted ? drawLog : nil
        )
        rememberedPrizeNames = session.prizeNames
        sessionStore.save(session)
    }
}
