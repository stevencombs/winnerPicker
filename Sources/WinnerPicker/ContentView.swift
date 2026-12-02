import SwiftUI

struct ContentView: View {
    @State private var model = DrawModel()

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            switch model.screen {
            case .entry:
                EntryView(model: model)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            case .fanfare:
                FanfareView(model: model)
                    .transition(.opacity.combined(with: .scale(scale: 1.03)))
            }
        }
        .animation(.easeInOut(duration: 0.45), value: model.screen)
        .frame(minWidth: 760, minHeight: 680)
        .alert("Add some names first", isPresented: $model.showEmptyAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Paste a list of names separated by commas or new lines, then click Winner.")
        }
        .alert("No one left to draw", isPresented: $model.showPoolAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Everyone else was already drawn as a no-show. Use New Drawing to start over with the full list.")
        }
    }
}
