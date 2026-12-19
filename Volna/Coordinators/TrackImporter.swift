import UIKit
import UniformTypeIdentifiers

final class TrackImporter: NSObject, UIDocumentPickerDelegate {
    private var onSelect: ((URL) -> Void)?

    func chooseFile(for track: Track, from presenter: UIViewController, onSelect: @escaping (URL) -> Void) {
        self.onSelect = onSelect
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.mp3], asCopy: true)
        picker.delegate = self
        picker.title = track.title
        presenter.present(picker, animated: true)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        onSelect = nil
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        defer { onSelect = nil }
        if let url = urls.first { onSelect?(url) }
    }
}
