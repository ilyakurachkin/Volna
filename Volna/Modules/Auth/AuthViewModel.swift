struct AuthViewModel {
    func validationError(email: String, password: String, register: Bool) -> String? {
        guard email.contains("@"), !password.isEmpty else {
            return String(localized: "Enter your email and password.")
        }
        if register && password.count < 6 {
            return String(localized: "Your password must be at least 6 characters long.")
        }
        return nil
    }
}
