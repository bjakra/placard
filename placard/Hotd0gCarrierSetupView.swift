import SwiftUI
import UniformTypeIdentifiers

// One-time setup for the hotd0g route (iOS 27.3 beta 2 and later).
//
// hotd0g forges FileProvider bookmarks, which needs one real bookmark
// to copy the opaque prefix from (see Hotd0g.m). Automatic sources —
// the app's shared Documents folder, iCloud Drive — usually provide
// one without asking. When none is found, the user picks any folder
// or file under "On My iPhone" / "On My iPad" once; only its bookmark
// is saved, the item itself is never read or copied.
struct Hotd0gCarrierSetupView: View {
    @Environment(\.dismiss) private var dismiss

    /// Called after an item was saved as the carrier.
    let onSaved: () -> Void

    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("Choose any folder or file under On My iPhone / On My iPad (or iCloud Drive). Placard saves only its FileProvider bookmark for hotd0g; the item itself is not read, copied or changed. You only need to do this again if the saved bookmark stops working.")
                    .font(.body)
                    .foregroundStyle(.secondary)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                VStack(spacing: 12) {
                    Button("Choose Folder") {
                        presentPicker(contentTypes: [.folder])
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)

                    Button("Choose a File Instead") {
                        presentPicker(contentTypes: [.item])
                    }
                    .buttonStyle(.glass)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                }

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
    }

    private func presentPicker(contentTypes: [UTType]) {
        errorMessage = nil
        // Present directly from the top-most UIKit view controller rather
        // than SwiftUI .fileImporter or an embedded representable, matching
        // WQ Files' working carrier picker. In-place mode (asCopy: false) is
        // required because a copied item has no FileProvider bookmark.
        DocumentPickerPresenter.present(
            contentTypes: contentTypes,
            asCopy: false,
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    handlePick(url)
                }
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
    }

    private func handlePick(_ url: URL) {
        NSLog("[Placard][hotd0g] handlePick url=%@", url.path)
        if placard_hotd0g_set_carrier_url(url) {
            onSaved()
            dismiss()
        } else {
            NSLog("[Placard][hotd0g] handlePick rejected url=%@", url.path)
            errorMessage = String(localized: "The selected item did not provide a FileProvider bookmark. Choose a folder or file under On My iPhone / On My iPad or another file provider.")
        }
    }
}
