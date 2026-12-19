import UIKit

final class DetailViewController: MusicListViewController {
    private let content: (MusicViewModel) -> [MusicSection]

    init(title: String, model: MusicViewModel, coordinator: AppCoordinator,
         content: @escaping (MusicViewModel) -> [MusicSection]) {
        self.content = content
        super.init(title: title, model: model, coordinator: coordinator)
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { nil }

    override func makeSections() -> [MusicSection] { content(model) }
}
