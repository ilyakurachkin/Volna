import Combine

@MainActor
protocol MiniPlayerControls: AnyObject {
    var changes: PassthroughSubject<Void, Never> { get }
    var progress: PassthroughSubject<Double, Never> { get }
    var current: Track? { get }
    var isPlaying: Bool { get }
    var duration: Double { get }
    var elapsed: Double { get }
    func togglePlayback()
    func next()
}

@MainActor
protocol PlaybackControls: MiniPlayerControls {
    var isLoading: Bool { get }
    var orderedTracks: [Track] { get }
    var shuffled: Bool { get }
    var repeatMode: RepeatMode { get }
    func previous()
    func previousTrack()
    func selectQueuedTrack(_ track: Track)
    func toggleShuffle()
    func cycleRepeat()
    func scrub(to seconds: Double)
}

extension AudioPlayerService: PlaybackControls {}
