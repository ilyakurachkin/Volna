import AVFoundation
import Combine

@MainActor
final class AudioPlayerService {
    let changes = PassthroughSubject<Void, Never>()
    let progress = PassthroughSubject<Double, Never>()
    var source: ((Track) async -> URL?)?
    var onPlay: ((Track) -> Void)?
    var onError: ((Error) -> Void)?

    private var player = AVPlayer()
    private var prepared: (track: Track, player: AVPlayer)?
    private var preloadTask: Task<Void, Never>?
    private var preloadObserver: NSKeyValueObservation?
    let audioSession = PlaybackSession()
    private var queue = PlaybackQueue()
    private var original: [Track] = []
    private var timeObserver: Any?
    private var statusObserver: NSKeyValueObservation?
    private var itemObserver: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?
    private var loadTask: Task<Void, Never>?
    private(set) var repeatMode = RepeatMode.off
    private(set) var shuffled = false
    private(set) var isLoading = false
    private var wantsPlayback = false
    private var pendingSeek: Double?
    private var seekVersion = 0
    private var recordedCurrentItem = false

    var playbackRate: Double { player.timeControlStatus == .playing ? Double(player.rate) : 0 }
    var currentIndex: Int { queue.index }
    var canAdvance: Bool { queue.index + 1 < queue.order.count || repeatMode == .all }
    var orderedTracks: [Track] { queue.order }
    func selectQueuedTrack(_ track: Track) {
        guard queue.order.contains(track) else { return }
        queue.configure(queue.order, current: track, shuffled: false)
        load(track)
    }

    var current: Track? { queue.current }
    var isPlaying: Bool { player.timeControlStatus != .paused || wantsPlayback && isLoading }
    var elapsed: Double {
        if let pendingSeek { return pendingSeek }
        let seconds = player.currentTime().seconds
        return seconds.isFinite ? seconds : 0
    }
    var duration: Double {
        let duration = player.currentItem?.duration.seconds ?? 0
        if duration.isFinite && duration > 0 { return duration }
        return Double(current?.duration ?? 0)
    }

    init() { observePlayer() }

    // MARK: - Наблюдение за плеером

    private func observePlayer() {
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
                                                      queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.pendingSeek == nil else { return }
                self.progress.send(self.elapsed)
            }
        }
        statusObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in self?.updatePlaybackState() }
        }
    }

    deinit {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        loadTask?.cancel()
        preloadTask?.cancel()
    }

    // MARK: - Управление воспроизведением

    func play(_ track: Track, in tracks: [Track]) {
        original = tracks
        queue.configure(original, current: track, shuffled: shuffled)
        load(track)
    }

    func togglePlayback() {
        guard let current else { return }
        if isLoading {
            wantsPlayback.toggle()
            if wantsPlayback { player.play() }
            else { player.pause() }
        } else if player.timeControlStatus != .paused {
            wantsPlayback = false
            player.pause()
        } else if player.currentItem == nil || player.currentItem?.status == .failed {
            load(current)
        } else {
            if duration > 0, elapsed >= duration - 0.2 { seek(to: 0) }
            wantsPlayback = true
            player.play()
        }
        changes.send()
    }

    func previous() {
        if elapsed > 3 { seek(to: 0) }
        else { previousTrack() }
    }

    // Свайп всегда выбирает соседнюю запись, даже после трёх секунд звучания.
    func previousTrack() { advance(-1) }

    func next() { advance(1) }

    // Отпускание на краю шкалы переключает трек, внутри шкалы — перематывает.
    // MARK: - Перемотка

    func scrub(to seconds: Double) {
        guard duration > 0 else { return }
        if seconds >= duration - 0.01, queue.index + 1 < queue.order.count || repeatMode == .all {
            advance(1)
        } else if seconds <= 0.01, queue.index > 0 || repeatMode == .all {
            advance(-1)
        } else {
            seek(to: seconds)
        }
    }

    func seek(to seconds: Double) {
        guard let item = player.currentItem else { return }
        // Пока загружается фрагмент, показываем выбранную позицию.
        seekVersion += 1
        let version = seekVersion
        let target = min(max(seconds, 0), duration)
        pendingSeek = target
        progress.send(target)
        item.cancelPendingSeeks()
        let tolerance = CMTime(seconds: 0.1, preferredTimescale: 600)
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600),
                    toleranceBefore: tolerance, toleranceAfter: tolerance) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.seekVersion == version else { return }
                self.pendingSeek = nil
                self.progress.send(self.elapsed)
                self.changes.send()
            }
        }
    }

    // MARK: - Очередь и повтор

    func toggleShuffle() {
        shuffled.toggle()
        if let current { queue.configure(original, current: current, shuffled: shuffled) }
        refreshPreload()
        changes.send()
    }

    func cycleRepeat() {
        repeatMode = repeatMode.next
        refreshPreload()
        changes.send()
    }

    func stop() {
        discardPreload()
        loadTask?.cancel()
        resetItem()
        queue = PlaybackQueue()
        original = []
        isLoading = false
        wantsPlayback = false
        changes.send()
        audioSession.deactivate()
    }

    private func advance(_ step: Int, automatic: Bool = false) {
        if let track = queue.move(step, repeatMode: repeatMode, automatic: automatic) {
            load(track)
        } else if automatic {
            wantsPlayback = false
            player.pause()
            changes.send()
        }
    }

    private func resetItem() {
        seekVersion += 1
        pendingSeek = nil
        player.currentItem?.cancelPendingSeeks()
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
        itemObserver = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        recordedCurrentItem = false
    }

    // MARK: - Предзагрузка

    // Готовим один следующий трек только после начала воспроизведения текущего.
    func refreshPreload(for trackID: String? = nil) {
        if let trackID, prepared?.track.id != trackID { return }
        discardPreload()
        var upcoming = queue
        guard recordedCurrentItem,
              let track = upcoming.move(1, repeatMode: repeatMode, automatic: true) else { return }
        preloadTask = Task { [weak self] in
            guard let url = await self?.source?(track), !Task.isCancelled, let self else { return }
            let item = AVPlayerItem(url: url)
            item.preferredForwardBufferDuration = 4
            let standby = AVPlayer(playerItem: item)
            prepared = (track, standby)
            preloadObserver = standby.observe(\.status, options: [.initial, .new]) { [weak self] player, _ in
                Task { @MainActor in self?.prepareIfReady(player) }
            }
        }
    }

    private func prepareIfReady(_ standby: AVPlayer) {
        // К моменту ответа пользователь мог переключиться на другой трек.
        guard preloadObserver != nil, prepared?.player === standby else { return }
        guard standby.status == .readyToPlay else { return }
        preloadObserver = nil
        standby.preroll(atRate: 1) { _ in }
    }

    private func discardPreload() {
        preloadTask?.cancel()
        preloadTask = nil
        preloadObserver = nil
        prepared?.player.cancelPendingPrerolls()
        prepared = nil
    }

    // MARK: - Загрузка текущего трека

    private func load(_ track: Track) {
        loadTask?.cancel()
        let standby = prepared?.track == track ? prepared?.player : nil
        discardPreload()
        resetItem()
        wantsPlayback = true
        isLoading = true
        progress.send(0)
        changes.send()

        if let standby, let item = standby.currentItem, standby.status != .failed, item.status != .failed {
            if let timeObserver { player.removeTimeObserver(timeObserver) }
            statusObserver = nil
            player = standby
            observePlayer()
            start(item)
            return
        }

        loadTask = Task { [weak self] in
            guard let self else { return }
            let url = await source?(track)
            guard !Task.isCancelled else { return }
            do {
                guard let url else { throw DataError.media }
                try await audioSession.activate()
                guard !Task.isCancelled else { return }
                let item = AVPlayerItem(url: url)
                item.preferredForwardBufferDuration = 4
                player.replaceCurrentItem(with: item)
                start(item)
            } catch {
                wantsPlayback = false
                isLoading = false
                changes.send()
                onError?(error)
            }
        }
    }

    private func start(_ item: AVPlayerItem) {
        let itemID = ObjectIdentifier(item)
        itemObserver = item.observe(\.status, options: [.initial, .new]) { [weak self] _, _ in
            Task { @MainActor in self?.updateStatus(itemID) }
        }
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime,
                                                               object: item, queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, let current = self.player.currentItem else { return }
                guard ObjectIdentifier(current) == itemID, self.pendingSeek == nil else { return }
                self.advance(1, automatic: true)
            }
        }
        if wantsPlayback { player.playImmediately(atRate: 1) }
        changes.send()
    }

    private func updateStatus(_ itemID: ObjectIdentifier) {
        guard let item = player.currentItem, ObjectIdentifier(item) == itemID, isLoading else { return }
        switch item.status {
        case .readyToPlay:
            isLoading = false
            if wantsPlayback && player.rate == 0 { player.play() }
            updatePlaybackState()
            return
        case .failed:
            isLoading = false
            wantsPlayback = false
            onError?(item.error ?? DataError.media)
        default:
            return
        }
        changes.send()
    }

    private func updatePlaybackState() {
        if player.timeControlStatus == .playing, !recordedCurrentItem, let current {
            recordedCurrentItem = true
            refreshPreload()
            onPlay?(current)
        }
        changes.send()
    }

}
