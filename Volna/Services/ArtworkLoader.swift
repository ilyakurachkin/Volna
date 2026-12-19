import UIKit

@MainActor
enum ArtworkLoader {
    private static let cache = NSCache<NSURL, UIImage>()

    private static var loading: [URL: Task<UIImage?, Never>] = [:]

    static func image(for track: Track) async -> UIImage? {
        if let cover = track.localCover, let image = UIImage(contentsOfFile: cover.path) {
            return image
        }
        guard let name = track.artwork else { return nil }
        if name.hasPrefix("Genre") { return UIImage(named: name) }
        guard let url = URL(string: name), url.scheme == "https" else {
            guard let file = Bundle.main.url(forResource: name, withExtension: "jpg") else { return nil }
            return UIImage(contentsOfFile: file.path)
        }
        if let image = cache.object(forKey: url as NSURL) { return image }
        if let task = loading[url] { return await task.value }

        // Для списка, мини-плеера и экрана блокировки достаточно одного запроса.
        let task = Task<UIImage?, Never> {
            guard let data = try? await HTTPClient.request(url) else { return nil }
            return UIImage(data: data)
        }
        loading[url] = task
        let image = await task.value
        loading[url] = nil
        if let image { cache.setObject(image, forKey: url as NSURL) }
        return image
    }
}
