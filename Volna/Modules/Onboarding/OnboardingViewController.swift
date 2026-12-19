import AVFoundation
import UIKit

final class OnboardingViewController: UIViewController {
    private let screen: OnboardingView = { OnboardingView() }()
    private let player: AudioPlayerService
    private let introTrack: () -> Track?
    private let intro = AVPlayer()
    private let previews = StylePreviewPlayer()
    private enum Step {
        case intro(Int)
        case styles
        case tuning
    }

    private var step = Step.intro(0)
    private var index = 0
    private var track: StylePreview { StylePreview.all[index] }
    private var selection: [Genre] = []
    private var tuningTask: Task<Void, Never>?
    private var activationTask: Task<Void, Never>?
    private var timer: Timer?
    private var endObserver: NSObjectProtocol?
    private var visible = false
    private var ready = false
    private var paused = false
    private var muted = false
    var onFinish: ((Genre) -> Void)?

    init(player: AudioPlayerService, introTrack: @escaping () -> Track?) {
        self.player = player
        self.introTrack = introTrack
        super.init(nibName: nil, bundle: nil)
        overrideUserInterfaceStyle = .dark
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() { view = screen }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupActions()
        intro.volume = 0.6
        if player.isPlaying { player.togglePlayback() }
        screen.showSound(muted: false)
        displayPage(0)
    }

    private func setupActions() {
        screen.onNext = { [weak self] in self?.advance() }
        screen.onSkip = { [weak self] in self?.chooseStyles() }
        screen.onBack = { [weak self] in self?.back() }
        screen.onMove = { [weak self] delta in self?.move(delta) }
        screen.onToggle = { [weak self] in self?.toggleSelection() }
        screen.onTune = { [weak self] in self?.startTuning() }
        screen.onSound = { [weak self] in self?.toggleSound() }
        screen.onPlay = { [weak self] in self?.togglePlay() }
        screen.onSeek = { [weak self] value in
            self?.previews.seek(value)
            if self?.paused == true { self?.togglePlay() }
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        visible = true
        activateMusic()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        visible = false
        intro.pause()
        previews.setPlaying(false)
        timer?.invalidate()
    }

    deinit {
        activationTask?.cancel()
        tuningTask?.cancel()
        timer?.invalidate()
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
    }

    // MARK: - Страницы вступления

    private func displayPage(_ index: Int) {
        step = .intro(index)
        let pages = OnboardingPage.all
        screen.display(pages[index], index: index, count: pages.count)
        if ready && visible && !muted { playIntro() }
    }

    private func advance() {
        guard case .intro(let page) = step else { return }
        if page + 1 < OnboardingPage.all.count { displayPage(page + 1) }
        else { chooseStyles() }
    }

    // MARK: - Выбор стилей

    private func chooseStyles() {
        intro.pause()
        step = .styles
        move(0)
        startProgress()
    }

    private func move(_ delta: Int) {
        let count = StylePreview.all.count
        index = (index + delta + count) % count
        paused = false
        if ready { previews.select(track.key, playing: visible, muted: muted) }
        screen.showPicker(index: index, selection: selection)
        screen.showPlayback(ready)
    }

    private func toggleSelection() {
        let genre = track.genre
        if let position = selection.firstIndex(of: genre) {
            selection.remove(at: position)
        } else {
            selection.append(genre)
        }
        screen.showSelection(selection)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func back() {
        switch step {
        case .intro(let page) where page > 0: displayPage(page - 1)
        case .styles:
            timer?.invalidate()
            previews.setPlaying(false)
            displayPage(OnboardingPage.all.count - 1)
        default: break
        }
    }

    // MARK: - Настройка волны

    private func startTuning() {
        guard case .styles = step, let genre = selection.last else { return }
        step = .tuning
        timer?.invalidate()
        screen.showTuning(selection, track: track)
        tuningTask = Task { [weak self] in
            let start = CACurrentMediaTime()
            let duration = 10.0
            var fading = false
            while !Task.isCancelled {
                let elapsed = CACurrentMediaTime() - start
                let progress = min(1, elapsed / (duration - 0.2))
                self?.screen.showTuningProgress(Int(progress * 100))
                if !fading && elapsed >= duration - 1 {
                    fading = true
                    self?.previews.setVolume(0, duration: 1)
                }
                if elapsed >= duration {
                    self?.finish(with: genre)
                    return
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    private func startProgress() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.previews.readProgress { [weak self] value in self?.screen.showProgress(value) }
        }
    }

    // MARK: - Музыка и управление звуком

    private func activateMusic() {
        guard visible, activationTask == nil else { return }
        let session = player.audioSession
        activationTask = Task { [weak self] in
            defer { self?.activationTask = nil }
            do {
                try await session.activate()
                guard let self, !Task.isCancelled, self.visible else { return }
                self.ready = true
                self.previews.prepare(StylePreview.all.map(\.key))
                if case .intro = self.step {
                    if !self.muted { self.playIntro() }
                } else {
                    self.previews.select(self.track.key, playing: !self.paused, muted: self.muted)
                    self.screen.showPlayback(!self.paused)
                }
            } catch {
                self?.muted = true
                self?.screen.showSound(muted: true)
            }
        }
    }

    private func playIntro() {
        if intro.currentItem == nil || intro.currentItem?.status == .failed {
            let home = introTrack()
            let address = home?.audio ?? "https://volna-6abae.web.app/tracks/mp3-rock.mp3"
            guard let url = URL(string: address) else { return }
            let item = AVPlayerItem(url: url)
            if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
            endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime,
                                                                 object: item, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    guard let self, case .intro = self.step, self.visible, !self.muted else { return }
                    self.intro.seek(to: .zero)
                    self.intro.play()
                }
            }
            intro.replaceCurrentItem(with: item)
        }
        intro.play()
    }

    private func toggleSound() {
        muted.toggle()
        screen.showSound(muted: muted)
        guard ready else {
            activateMusic()
            return
        }
        if case .intro = step {
            if muted { intro.pause() } else { playIntro() }
        } else {
            previews.setVolume(muted ? 0 : 0.6)
        }
    }

    private func togglePlay() {
        guard ready else {
            muted = false
            screen.showSound(muted: false)
            activateMusic()
            return
        }
        paused.toggle()
        previews.setPlaying(!paused)
        screen.showPlayback(!paused)
    }

    // MARK: - Завершение вступления

    private func finish(with genre: Genre) {
        visible = false
        intro.pause()
        intro.replaceCurrentItem(with: nil)
        previews.stop()
        activationTask?.cancel()
        if (ready || activationTask != nil) && player.current == nil {
            player.audioSession.deactivate()
        }
        onFinish?(genre)
        onFinish = nil
    }
}
