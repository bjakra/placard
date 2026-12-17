import UIKit
import UniformTypeIdentifiers

/// Presents `UIDocumentPickerViewController` directly from the top-most UIKit
/// view controller with `.formSheet` presentation and a strongly retained
/// delegate.
///
/// Presenting from UIKit avoids SwiftUI `.fileImporter` / representable sheet
/// issues on iPadOS 27.3 where the folder picker's confirmation affordance
/// fails to respond, and lets each call site choose `asCopy` explicitly
/// instead of relying on a global `UIDocumentPickerViewController` swizzle.
@MainActor
final class DocumentPickerPresenter: NSObject,
    UIDocumentPickerDelegate,
    UIAdaptivePresentationControllerDelegate
{
    private static var active: DocumentPickerPresenter?

    private let onResult: @MainActor (Result<[URL], Error>) -> Void

    private init(onResult: @escaping @MainActor (Result<[URL], Error>) -> Void) {
        self.onResult = onResult
        super.init()
    }

    static func present(
        contentTypes: [UTType],
        asCopy: Bool,
        allowsMultipleSelection: Bool = false,
        onResult: @escaping @MainActor (Result<[URL], Error>) -> Void
    ) {
        guard let topVC = topViewController() else {
            NSLog("[Placard][picker] no top view controller available to present picker")
            onResult(.failure(PickerPresentationError.noPresenter))
            return
        }

        let presenter = DocumentPickerPresenter(onResult: onResult)
        active = presenter

        let picker = UIDocumentPickerViewController(
            forOpeningContentTypes: contentTypes,
            asCopy: asCopy
        )
        picker.allowsMultipleSelection = allowsMultipleSelection
        picker.delegate = presenter
        picker.modalPresentationStyle = .formSheet
        picker.presentationController?.delegate = presenter

        let typeNames = contentTypes.map(\.identifier).joined(separator: ",")
        NSLog(
            "[Placard][picker] presenting types=%@ asCopy=%d multiple=%d from=%@",
            typeNames,
            asCopy ? 1 : 0,
            allowsMultipleSelection ? 1 : 0,
            String(describing: type(of: topVC))
        )
        topVC.present(picker, animated: true)
    }

    private func finish(_ result: Result<[URL], Error>) {
        if Self.active === self {
            Self.active = nil
        }
        onResult(result)
    }

    func documentPicker(
        _ controller: UIDocumentPickerViewController,
        didPickDocumentsAt urls: [URL]
    ) {
        let paths = urls.map(\.path).joined(separator: ", ")
        NSLog("[Placard][picker] didPick count=%lu paths=%@", UInt(urls.count), paths)
        finish(.success(urls))
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        NSLog("[Placard][picker] cancelled")
        finish(.success([]))
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        NSLog("[Placard][picker] dismissed interactively")
        finish(.success([]))
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        let activeScene = scenes.first { $0.activationState == .foregroundActive }
            ?? scenes.first { $0.activationState == .foregroundInactive }
            ?? scenes.first
        let keyWindow = activeScene?.windows.first(where: \.isKeyWindow)
            ?? activeScene?.windows.first
        var current = keyWindow?.rootViewController
        while let presented = current?.presentedViewController, !presented.isBeingDismissed {
            current = presented
        }
        return current
    }
}

private enum PickerPresentationError: LocalizedError {
    case noPresenter

    var errorDescription: String? {
        String(localized: "Unable to present the file picker.")
    }
}
