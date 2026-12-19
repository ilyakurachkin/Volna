import UIKit

struct OnboardingPage {
    let title: String
    let message: String
    let animation: String
    let color: UIColor

    static let all = [
        OnboardingPage(
            title: String(localized: "FROM ROCK\nTO METAL"),
            message: String(localized: "Eight genres, from the first chords of Home to the blast beats of brutal death metal."),
            animation: "Pulse",
            color: .init(red: 0.88, green: 1, blue: 0.04, alpha: 1)
        ),
        OnboardingPage(
            title: String(localized: "CHOOSE THE\nSTYLE"),
            message: String(localized: "The speed of thrash, the weight of doom or the raw energy of hardcore?"),
            animation: "Distortion",
            color: .init(red: 1, green: 0.39, blue: 0.21, alpha: 1)
        ),
        OnboardingPage(
            title: String(localized: "OF YOUR\nLIFE"),
            message: String(localized: "Which genres do you come back to, day after day?"),
            animation: "Vortex",
            color: .init(red: 0.71, green: 0.6, blue: 1, alpha: 1)
        )
    ]
}
