import SwiftUI

struct FindBar: View {
    @ObservedObject var reader: ReaderController
    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Find", text: $reader.findQuery)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 280)
                .focused($fieldFocused)
                .onSubmit { reader.find(backwards: false) }
                .onChange(of: reader.findQuery) { _ in reader.find(backwards: false) }
            ControlGroup {
                Button { reader.find(backwards: true) } label: { Image(systemName: "chevron.left") }
                    .help("Find Previous (⇧⌘G)")
                Button { reader.find(backwards: false) } label: { Image(systemName: "chevron.right") }
                    .help("Find Next (⌘G)")
            }
            .fixedSize()
            .disabled(reader.findQuery.isEmpty)
            if reader.findStatus == .notFound {
                Text("Not found")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Done") { reader.hideFind() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .onAppear { fieldFocused = true }
        .onChange(of: reader.findFocusRequest) { _ in fieldFocused = true }
    }
}
