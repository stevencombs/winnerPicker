import SwiftUI
import WinnerPickerCore

struct EntryView: View {
    @Bindable var model: DrawModel
    @FocusState private var editorFocused: Bool
    private let duplicateColor = Color(red: 0.96, green: 0.61, blue: 0.32)

    var body: some View {
        VStack(spacing: 0) {
            header
            prizeField
            editor
            ScrollView {
                VStack(spacing: 0) {
                    preview
                    listActions
                }
            }
            .scrollContentBackground(.hidden)
            .frame(maxHeight: .infinity)
            winnerButton
        }
        .padding(.horizontal, 40)
        .padding(.top, 36)
        .padding(.bottom, 32)
        .onAppear { editorFocused = true }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 36))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.gold, Theme.goldDeep],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Theme.gold.opacity(0.35), radius: 16, y: 4)

            Text("retroCombs winnerPicker")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.cream)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text("Paste Discord names. @ signs, emoji, and blank lines are cleaned up.")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .padding(.bottom, 22)
    }

    private var prizeField: some View {
        HStack(spacing: 12) {
            Text("Prize")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.muted)
            TextField("Optional, saved with the list", text: $model.prizeName)
                .textFieldStyle(.plain)
                .font(.system(size: 20, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.cream)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.elevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Theme.stroke, lineWidth: 1)
                )
        )
        .padding(.bottom, 14)
    }

    private var editor: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.elevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Theme.stroke, lineWidth: 1)
                )

            if model.rawInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("Ada Lovelace, Grace Hopper, Alan Turing, Katherine Johnson")
                    .font(.system(size: 28, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted.opacity(0.55))
                    .padding(20)
                    .allowsHitTesting(false)
            }

            TextEditor(text: $model.rawInput)
                .font(.system(size: 28, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.cream)
                .lineSpacing(6)
                .scrollContentBackground(.hidden)
                .focused($editorFocused)
                .padding(14)
        }
        .frame(minHeight: 180, maxHeight: 280)
    }

    private var preview: some View {
        let list = model.entrantList
        let ready = list.uniqueNames.count

        VStack(alignment: .leading, spacing: 6) {
            Text(countLabel(ready: ready, pasted: list.entries.count))
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(ready == 0 ? Theme.muted : Theme.gold)

            if let summary = list.cleaningSummary {
                Text(summary)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(Array(list.cleaningExamples.enumerated()), id: \.offset) { _, example in
                Text("\(example.from)  →  \(example.to)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }

            if let duplicates = list.duplicateSummary {
                Text(duplicates)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(duplicateColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !list.entries.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(Array(list.entries.prefix(16).enumerated()), id: \.offset) { _, entry in
                        Text(entry.isExtra ? "\(entry.displayName) · duplicate" : entry.displayName)
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundStyle(entry.isRepeated ? duplicateColor : Theme.cream)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Theme.elevated)
                            .overlay(
                                Capsule().stroke(entry.isRepeated ? duplicateColor : Theme.stroke, lineWidth: 1)
                            )
                            .clipShape(Capsule())
                    }

                    if list.entries.count > 16 {
                        Text("+\(list.entries.count - 16) more")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.gold)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    private var listActions: some View {
        let list = model.entrantList
        let showClear = !model.rawInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !model.prizeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return FlowLayout(spacing: 8) {
            if list.needsCleaning {
                Button("Tidy names", action: model.tidyNames)
                    .buttonStyle(ListActionStyle())
                    .accessibilityLabel("Tidy names")
            }
            if list.hasDuplicates {
                Button("Remove duplicates", action: model.removeDuplicates)
                    .buttonStyle(ListActionStyle())
                    .accessibilityLabel("Remove duplicates")
            }
            if model.canSaveDrawLog {
                Button("Save draw log", action: model.saveDrawLog)
                    .buttonStyle(ListActionStyle())
                    .accessibilityLabel("Save draw log")
                    .help("Saves a Markdown log in Documents/winnerPicker Logs")
            }
            if showClear {
                Button("Clear saved list", action: model.clearSavedList)
                    .buttonStyle(ListActionStyle())
                    .accessibilityLabel("Clear saved list")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 18)
    }

    private func countLabel(ready: Int, pasted: Int) -> String {
        if ready == 0 { return "No names yet" }
        if pasted == ready {
            return "\(ready) \(ready == 1 ? "name" : "names") ready"
        }
        return "\(pasted) pasted, \(ready) unique"
    }

    private var winnerButton: some View {
        Button(action: model.pickWinner) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                Text("Winner")
            }
            .font(.system(size: 22, weight: .bold, design: .rounded))
            .foregroundStyle(Color(red: 0.12, green: 0.09, blue: 0.04))
            .frame(maxWidth: 360)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [Theme.gold, Theme.goldDeep],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Theme.gold.opacity(0.35), radius: 20, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Winner")
        .keyboardShortcut(.defaultAction)
        .disabled(model.names.isEmpty)
        .opacity(model.names.isEmpty ? 0.45 : 1)
    }
}

private struct ListActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(Theme.cream)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Theme.elevated.opacity(0.85))
            .overlay(Capsule().stroke(Theme.stroke, lineWidth: 1))
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
