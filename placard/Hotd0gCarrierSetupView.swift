import SwiftUI
import UniformTypeIdentifiers
import UIKit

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
            Group {
                if isPickingFolder {
                    Hotd0gFolderPicker(onPick: handlePick)
                        .ignoresSafeArea()
                } else {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Choose any folder under On My iPhone. Placard saves only its FileProvider bookmark for hotd0g; the folder itself is not read, copied or changed. You only need to do this again if the saved bookmark stops working.")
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
                }
            }
            .navigationTitle("Set Up Folder Access")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func handlePick(_ url: URL?) {
        isPickingFolder = false
        guard let url else { return }   // cancelled: stay on the explanation
        if placard_hotd0g_set_carrier_url(url) {
            onSaved()
            dismiss()
        } else {
            errorMessage = String(localized: "The selected folder did not provide a FileProvider bookmark. Choose a folder under On My iPhone or another file provider.")
        }
    }
}

// The folder picker itself, with asCopy: false — a copied folder would
// lose the FileProvider bookmark this setup exists to save. (The
// .tendies import picker is the exception; see ContentView.swift.)
private struct Hotd0gFolderPicker: UIViewControllerRepresentable {
    let onPick: (URL?) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(
            forOpeningContentTypes: [UTType.folder],
            asCopy: false
        )
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let onPick: (URL?) -> Void

        init(onPick: @escaping (URL?) -> Void) {
            self.onPick = onPick
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onPick(urls.first)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onPick(nil)
        }
    }
}
