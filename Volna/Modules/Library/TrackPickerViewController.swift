import SnapKit
import UIKit

final class TrackPickerViewController: MusicListViewController, UISearchBarDelegate {
    private let playlist: Playlist
    private let editable: Bool
    private var choosing = false
    private var currentPlaylist: Playlist? {
        guard editable else { return playlist }
        return model.library.playlists.first { item in item.id == playlist.id }
    }

    private let cover: UIImageView = {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        view.layer.cornerRadius = 20
        view.layer.cornerCurve = .continuous
        view.clipsToBounds = true
        return view
    }()

    private let header: UIView = { UIView() }()
    private var showingPicker: Bool?

    private var selectedIDs: [String] = []

    private let searchBar: UISearchBar = {
        let bar = UISearchBar()
        bar.placeholder = String(localized: "Track, band, album or genre")
        bar.searchBarStyle = .minimal
        bar.sizeToFit()
        return bar
    }()

    private let addButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Palette.accent
        config.baseForegroundColor = .black
        config.cornerStyle = .capsule
        config.image = UIImage(systemName: "plus")
        config.imagePadding = 8
        let button = UIButton(configuration: config)
        button.isHidden = true
        return button
    }()

    init(playlist: Playlist, editable: Bool, model: MusicViewModel, coordinator: AppCoordinator) {
        self.playlist = playlist
        self.editable = editable
        super.init(title: playlist.displayTitle, model: model, coordinator: coordinator)
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.addSubview(addButton)
        addButton.addTarget(self, action: #selector(save), for: .touchUpInside)
        addButton.snp.makeConstraints { make in
            make.centerX.equalTo(view.safeAreaLayoutGuide)
            make.width.lessThanOrEqualTo(420)
            make.width.lessThanOrEqualTo(view.safeAreaLayoutGuide).offset(-36)
            make.width.equalTo(view.safeAreaLayoutGuide).offset(-36).priority(999)
            make.height.equalTo(50)
            make.bottom.lessThanOrEqualTo(view.keyboardLayoutGuide.snp.top).offset(-10)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(-10).priority(999)
        }
        searchBar.delegate = self
        tableView.sectionHeaderHeight = .leastNormalMagnitude
        header.addSubview(cover)
        header.addSubview(searchBar)
        tableView.tableHeaderView = header
        updateHeaderSize()
    }

    private func updateHeaderSize() {
        let width = tableView.bounds.width
        guard width > 0 else { return }
        let side = min(236, width * 0.56, view.bounds.height * 0.30)
        let height = side + (searchBar.isHidden ? 26 : 82)
        cover.frame = CGRect(x: (width - side) / 2, y: 8, width: side, height: side)
        searchBar.frame = CGRect(x: 10, y: side + 20, width: width - 20, height: 54)
        if header.frame.size != CGSize(width: width, height: height) {
            header.frame.size = CGSize(width: width, height: height)
            tableView.tableHeaderView = header
        }
    }

    private func displayHeader(picking: Bool, empty: Bool) {
        let lists = editable ? model.library.playlists : model.catalog.playlists
        let index = lists.firstIndex { item in item.id == playlist.id } ?? 0
        cover.image = GenrePoster.posters[PlaylistPoster.theme(at: index)]
        searchBar.isHidden = !picking
        if !editable || empty {
            navigationItem.rightBarButtonItem = nil
        } else if picking {
            navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(togglePicker))
        } else {
            let plus = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(togglePicker))
            plus.accessibilityLabel = String(localized: "Add tracks")
            navigationItem.rightBarButtonItem = plus
        }
        guard showingPicker != picking else { return }
        showingPicker = picking
        view.setNeedsLayout()
    }

    @objc private func togglePicker() {
        choosing.toggle()
        clearSelection()
        reload()
        tableView.setContentOffset(CGPoint(x: 0, y: -tableView.adjustedContentInset.top), animated: false)
    }

    private func clearSelection() {
        selectedIDs.removeAll()
        searchBar.resignFirstResponder()
        searchBar.text = nil
        addButton.isHidden = true
    }

    override func makeSections() -> [MusicSection] {
        guard let current = currentPlaylist else {
            clearSelection()
            displayHeader(picking: false, empty: true)
            return []
        }
        let emptyPlaylist = current.trackIDs.isEmpty
        let picking = editable && (emptyPlaylist || choosing)
        displayHeader(picking: picking, empty: emptyPlaylist)
        if !picking {
            addButton.isHidden = true
            return DetailSections.playlist(current, catalog: model.catalog)
        }
        return selectionSections()
    }

    private func selectionSections() -> [MusicSection] {
        let available = model.availableTracks(for: playlist, query: "")
        let ids = Set(available.map(\.id))
        selectedIDs.removeAll { id in !ids.contains(id) }
        updateButton()
        let query = searchBar.text ?? ""
        let tracks = query.isEmpty ? available : model.availableTracks(for: playlist, query: query)
        let empty: String
        if model.catalog.tracks.isEmpty {
            empty = model.status.isEmpty ? String(localized: "No tracks in the catalog yet") : model.status
        } else if available.isEmpty {
            empty = String(localized: "All tracks are already in this playlist.")
        } else {
            empty = String(localized: "No results for this search.")
        }
        let rows = tracks.map { track in
            MusicRow.choice(track, checked: selectedIDs.contains(track.id)) { [weak self] in
                self?.toggle(track)
            }
        }
        return [MusicSection(title: nil, rows: rows.isEmpty ? [.notice(empty)] : rows)]
    }

    private func toggle(_ track: Track) {
        if let index = selectedIDs.firstIndex(of: track.id) {
            selectedIDs.remove(at: index)
        } else {
            selectedIDs.append(track.id)
        }
        reload()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateHeaderSize()
        // Последнюю песню можно прокрутить выше клавиатуры и кнопки.
        let keyboardTop = view.keyboardLayoutGuide.layoutFrame.minY
        let safeBottom = view.safeAreaLayoutGuide.layoutFrame.maxY
        let coveredHeight = max(0, safeBottom - keyboardTop)
        let inset = coveredHeight + (addButton.isHidden ? 0 : 70)
        if tableView.contentInset.bottom != inset {
            tableView.contentInset.bottom = inset
        }
    }

    private func updateButton() {
        addButton.isHidden = selectedIDs.isEmpty
        view.setNeedsLayout()
        guard !selectedIDs.isEmpty else { return }
        var title = AttributedString(String(format: String(localized: "Add (%d)"), selectedIDs.count))
        title.font = UIFont.systemFont(ofSize: 17, weight: .bold)
        addButton.configuration?.attributedTitle = title
    }

    @objc private func save() {
        guard !selectedIDs.isEmpty else { return }
        let ids = selectedIDs
        choosing = false
        clearSelection()
        model.addTracks(ids, to: playlist)
        reload()
        tableView.setContentOffset(CGPoint(x: 0, y: -tableView.adjustedContentInset.top), animated: false)
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) { reload() }
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) { searchBar.resignFirstResponder() }
}
