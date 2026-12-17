import SwiftUI
import UniformTypeIdentifiers

// One-time setup for the hotd0g route (iOS 27.3 beta 2 and later).
//
// hotd0g forges FileProvider bookmarks, which needs one real bookmark
// to copy the opaque prefix from (see Hotd0g.m). Automatic sources —
// the app's shared Documents folder, iCloud Drive — usually provide
// one without asking. When none is found, the user picks any folder
// under "On My iPhone" once; only its bookmark is saved, the folder
// itself is never read or copied.
struct Hotd0gCarrierSetupView: View {
    @Environment(\.dismiss) private var dismiss

    /// Called after a folder was saved as the carrier.
    let onSaved: () -> Void

    @State private var isPickingFolder = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("Choose any folder under On My iPhone. In the picker, navigate into the folder you want, then tap Open at the top right. Placard saves only its FileProvider bookmark for hotd0g; the folder itself is not read, copied or changed. You only need to do this again if the saved bookmark stops working.")
                    .font(.body)
                    .foregroundStyle(.secondary)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                Button("Choose Folder") {
                    isPickingFolder = true
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)

                Spacer()
            }
            .padding(20)
            .navigationTitle("Set Up Folder Access")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        // Present the picker modally through SwiftUI. Embedding a
        // UIDocumentPickerViewController in a representable inside this
        // sheet lets the user navigate into folders but its own navigation
        // bar, including the Open button that confirms the current folder,
        // is unavailable, so a folder can never be selected. In-place mode
        // is kept: a copied folder would have no FileProvider bookmark.
        // (The .tendies swizzle in ContentView leaves non-.tendies pickers
        // such as this one in their requested mode.)
        .fileImporter(
            isPresented: $isPickingFolder,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                handlePick(url)
            }
        }
    }

    private func handlePick(_ url: URL) {
        if placard_hotd0g_set_carrier_url(url) {
            onSaved()
            dismiss()
        } else {
            errorMessage = String(localized: "The selected folder did not provide a FileProvider bookmark. Choose a folder under On My iPhone or another file provider.")
        }
    }
}
