import UIKit

final class AuthViewController: UIViewController {
    private let model: SignInModel
    private let auth = AuthViewModel()
    private let form: AuthView = {
        AuthView()
    }()

    private var busy = false

    init(model: SignInModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() { view = form }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "Account")
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .close, target: self, action: #selector(close))
        form.onSubmit = { [weak self] in self?.submit() }
        form.configure(cloudEnabled: model.cloudEnabled, busy: busy)
        if !model.cloudEnabled {
            form.showStatus(String(localized: "Firebase is not connected yet."))
        }
    }

    private func submit() {
        guard !busy else { return }
        let (email, password, register) = form.credentials
        if let message = auth.validationError(email: email, password: password, register: register) {
            form.showStatus(message)
            return
        }
        setBusy(true)
        form.showStatus(nil)
        view.endEditing(true)
        Task {
            defer { setBusy(false) }
            do {
                try await model.signIn(email: email, password: password, register: register)
                dismiss(animated: true)
            } catch {
                form.showStatus(error.localizedDescription)
            }
        }
    }

    private func setBusy(_ active: Bool) {
        busy = active
        isModalInPresentation = active
        navigationItem.rightBarButtonItem?.isEnabled = !active
        form.configure(cloudEnabled: model.cloudEnabled, busy: active)
    }

    @objc private func close() { dismiss(animated: true) }
}
