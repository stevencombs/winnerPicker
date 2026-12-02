import AppKit
import UniformTypeIdentifiers
import WinnerPickerCore

/// Save panel aimed at `~/Documents/winnerPicker Logs`, created on demand.
@MainActor
enum DrawLogSavePanel {
    static func present(log: DrawLog) {
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.title = "Save draw log"
        panel.prompt = "Save"
        panel.nameFieldStringValue = log.suggestedFileName()
        if let markdownType = UTType(filenameExtension: "md") {
            panel.allowedContentTypes = [markdownType]
        } else {
            panel.allowedContentTypes = [.plainText]
        }
        if let directory = try? DrawLogLocation.defaultLogsDirectory() {
            panel.directoryURL = directory
        }

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try log.markdown().write(to: url, atomically: true, encoding: .utf8)
        } catch {
            let alert = NSAlert()
            alert.messageText = "Could not save the draw log"
            alert.informativeText = error.localizedDescription
            alert.alertStyle = .warning
            alert.runModal()
        }
    }
}
