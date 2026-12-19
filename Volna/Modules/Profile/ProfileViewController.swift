import UIKit

final class ProfileViewController: MusicListViewController {
    init(model: MusicViewModel, coordinator: AppCoordinator) {
        super.init(title: String(localized: "Profile"), model: model, coordinator: coordinator)
    }

    required init?(coder: NSCoder) { nil }

    override func makeSections() -> [MusicSection] {
        let account: [MusicRow]
        if let email = model.email {
            account = [
                .notice(email),
                .action(String(localized: "Sign out"), nil, "rectangle.portrait.and.arrow.right") { [weak self] in self?.confirmSignOut() }
            ]
        } else {
            account = [.notice(String(localized: "Guest")), .action(String(localized: "Sign in or sign up"),
                       model.cloudEnabled ? nil : String(localized: "Sign-in requires a Firebase project"),
                       "person.crop.circle.badge.plus") { [weak self] in self?.coordinator.showAuth() }]
        }
        var settings: [MusicRow] = [
            .action(String(localized: "Audio quality"), model.library.quality.displayName, "waveform.path") { [weak self] in
                guard let self else { return }
                self.choose(String(localized: "Audio quality"), options: AudioQuality.allCases, current: self.model.library.quality) { quality in
                    self.model.library.setQuality(quality)
                }
            }
        ]
        if !model.isGuest {
            settings.append(.action(String(localized: "Subscription"), "Pro", "star.fill") { [weak self] in
                self?.coordinator.showMessage("Volna Pro", String(localized: "Your account includes all Pro features."))
            })
        }
        return [MusicSection(title: String(localized: "Account"), rows: account), MusicSection(title: String(localized: "Settings"), rows: settings)]
    }

    private func choose(_ title: String, options: [AudioQuality], current: AudioQuality,
                        set: @escaping (AudioQuality) -> Void) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .alert)
        for option in options {
            let label = option.displayName + (option == current ? " ✓" : "")
            alert.addAction(UIAlertAction(title: label, style: .default) { _ in set(option) })
        }
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
        present(alert, animated: true)
    }

    private func confirmSignOut() {
        let alert = UIAlertController(title: String(localized: "Sign out of your account?"), message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: String(localized: "Sign out"), style: .destructive) { [weak self] _ in
            guard let self else { return }
            Task {
                do { try await self.model.signOut() }
                catch { self.coordinator.showError(error) }
            }
        })
        present(alert, animated: true)
    }
}
