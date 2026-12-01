import SwiftUI
import TurtleGitCore

struct CreateChangelistSheet: View {
    @Binding var name: String
    let accept: () -> Void
    let cancel: () -> Void
    @FocusState private var nameFocused: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Create Changelist").font(.headline)
            Text("Enter a name for the changelist:")
            TextField("", text: $name)
                .accessibilityLabel("Changelist name")
                .focused($nameFocused)
            HStack {
                Spacer()
                Button("Cancel", action: cancel).keyboardShortcut(.cancelAction)
                Button("OK", action: accept).keyboardShortcut(.defaultAction).disabled(name.isEmpty)
            }
        }.padding(16).frame(width: 360)
        .task { await Task.yield(); nameFocused = true }
    }
}

struct ChangelistFileMenu: View {
    let names: [GitReferenceName]
    let canRemove: Bool
    let create: () -> Void
    let move: (String?) -> Void
    let keep: Binding<Bool>

    var body: some View {
        let ordinaryNames = names.filter { $0.rawValue != GitChangelists.ignored }
        Divider()
        if canRemove {
            Button { move(nil) } label: { CommandLabel(title: "Remove from changelist", icon: .remove) }
        }
        Menu {
            Button(action: create) { CommandLabel(title: "<new changelist>", icon: .add) }
            Divider()
            Button { move(GitChangelists.ignored) } label: {
                CommandLabel(title: GitChangelists.ignored, icon: .ignore, localized: false)
            }
            if !ordinaryNames.isEmpty {
                Divider()
                ForEach(ordinaryNames, id: \.self) { name in
                    Button { move(name.rawValue) } label: {
                        CommandLabel(title: name.rawValue, icon: .mergeMarked, localized: false)
                    }
                    .help(changelistNameHelp(name, names: names))
                    .accessibilityLabel(changelistNameHelp(name, names: names))
                }
            }
        } label: { CommandLabel(title: "Move to changelist", icon: .mergeMoved) }
        Toggle(isOn: keep) { CommandLabel(title: "Keep changelists", icon: .mergeSave) }
    }
}
