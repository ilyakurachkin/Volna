import SnapKit
import UIKit

final class AuthView: UIView {
    private let email: UITextField = {
        let field = AuthView.makeField(String(localized: "Email"))
        field.textContentType = .username
        field.keyboardType = .emailAddress
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        return field
    }()

    private let password: UITextField = {
        let field = AuthView.makeField(String(localized: "Password"))
        field.isSecureTextEntry = true
        return field
    }()

    private let mode: UISegmentedControl = {
        let view = UISegmentedControl(items: [String(localized: "Log in"), String(localized: "Sign up")])
        view.selectedSegmentIndex = 0
        return view
    }()

    private let submit: UIButton = {
        let button = UIButton(type: .system)
        var configuration = UIButton.Configuration.filled()
        configuration.buttonSize = .large
        configuration.baseBackgroundColor = Palette.accent
        configuration.baseForegroundColor = .black
        button.configuration = configuration
        return button
    }()

    private let scroll: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.keyboardDismissMode = .interactive
        return scrollView
    }()

    private let status: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        return label
    }()

    private lazy var stack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [mode, email, password, submit, status])
        stack.axis = .vertical
        stack.spacing = 14
        return stack
    }()

    var onSubmit: (() -> Void)?

    var credentials: (email: String, password: String, register: Bool) {
        ((email.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
         password.text ?? "", mode.selectedSegmentIndex == 1)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Palette.background
        setupLayout()
        setupActions()
    }

    private func setupLayout() {
        email.snp.makeConstraints { make in make.height.greaterThanOrEqualTo(48) }
        password.snp.makeConstraints { make in make.height.greaterThanOrEqualTo(48) }
        addSubview(scroll)
        scroll.snp.makeConstraints { make in make.edges.equalTo(safeAreaLayoutGuide) }
        scroll.contentLayoutGuide.snp.makeConstraints { make in make.width.equalTo(scroll.frameLayoutGuide) }
        scroll.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.top.bottom.equalTo(scroll.contentLayoutGuide).inset(24)
            make.centerX.equalTo(scroll.contentLayoutGuide)
            make.width.lessThanOrEqualTo(scroll.frameLayoutGuide.snp.width).offset(-40)
            make.width.equalTo(420).priority(999)
        }
    }

    private func setupActions() {
        mode.addAction(UIAction { [weak self] _ in self?.updateButton() }, for: .valueChanged)
        submit.addAction(UIAction { [weak self] _ in self?.onSubmit?() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    func showStatus(_ message: String?) { status.text = message }

    func configure(cloudEnabled: Bool, busy: Bool) {
        let enabled = cloudEnabled && !busy
        mode.isEnabled = enabled
        email.isEnabled = enabled
        password.isEnabled = enabled
        submit.isEnabled = enabled
        updateButton(busy: busy)
    }

    private static func makeField(_ name: String) -> UITextField {
        let field = UITextField()
        field.placeholder = name
        field.accessibilityLabel = name
        field.borderStyle = .roundedRect
        field.font = .preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        return field
    }

    private func updateButton(busy: Bool = false) {
        let register = mode.selectedSegmentIndex == 1
        password.textContentType = register ? .newPassword : .password
        if busy {
            submit.configuration?.title = String(localized: "Please wait…")
        } else if register {
            submit.configuration?.title = String(localized: "Create account")
        } else {
            submit.configuration?.title = String(localized: "Sign in")
        }
    }
}
