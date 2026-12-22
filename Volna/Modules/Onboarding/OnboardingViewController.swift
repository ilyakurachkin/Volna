import UIKit
import SnapKit

final class OnboardingViewController: UIViewController {
    private let picker: OnboardingView = { OnboardingView() }()
    private let tuning: WaveTuningView = {
        let view = WaveTuningView()
        view.isHidden = true
        view.alpha = 0
        return view
    }()

    private var selection: [Genre] = []
    private var tuningTask: Task<Void, Never>?
    private var isLeaving = false
    var onFinish: ((Genre) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        view.addSubview(picker)
        view.addSubview(tuning)
        picker.snp.makeConstraints { make in make.edges.equalToSuperview() }
        tuning.snp.makeConstraints { make in make.edges.equalToSuperview() }
        picker.onSelect = { [weak self] genre in self?.toggle(genre) }
        picker.onTune = { [weak self] in self?.startTuning() }
    }

    private func toggle(_ genre: Genre) {
        guard !isLeaving else { return }
        if let index = selection.firstIndex(of: genre) {
            selection.remove(at: index)
        } else {
            selection.append(genre)
        }
        picker.display(selection)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    // MARK: - Переход через чёрный фон

    private func startTuning() {
        guard !isLeaving, let genre = selection.last else { return }
        isLeaving = true
        picker.isUserInteractionEnabled = false
        let reduced = UIAccessibility.isReduceMotionEnabled
        UIView.animate(withDuration: reduced ? 0 : 0.17, animations: {
            self.picker.alpha = 0
        }) { _ in
            self.picker.isHidden = true
            self.tuning.isHidden = false
            self.tuning.display(self.selection)
            UIView.animate(withDuration: reduced ? 0 : 0.28, animations: {
                self.tuning.alpha = 1
            }) { _ in
                self.runProgress(for: genre)
            }
        }
    }

    private func runProgress(for genre: Genre) {
        // Проценты отражают длительность анимации, каталог загружается отдельно.
        let duration = 3.35
        tuningTask = Task { [weak self] in
            let start = CACurrentMediaTime()
            while !Task.isCancelled {
                let elapsed = CACurrentMediaTime() - start
                let progress = min(1, elapsed / duration)
                self?.tuning.showProgress(progress)
                if progress >= 1 { break }
                try? await Task.sleep(nanoseconds: 33_000_000)
            }
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled else { return }
            self?.finish(genre)
        }
    }

    private func finish(_ genre: Genre) {
        let completion = onFinish
        onFinish = nil
        completion?(genre)
    }

    deinit { tuningTask?.cancel() }
}
