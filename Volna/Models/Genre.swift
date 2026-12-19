import Foundation

enum Genre: String, CaseIterable {
    case rock = "Rock"
    case hardcore = "Hardcore"
    case heavy = "Heavy Metal"
    case doom = "Doom Metal"
    case thrash = "Thrash Metal"
    case black = "Black Metal"
    case death = "Death Metal"
    case brutal = "Brutal Death Metal"

    var title: String { NSLocalizedString(rawValue, comment: "Music genre") }

    var poster: String {
        switch self {
        case .rock: return "GenreRock"
        case .hardcore: return "GenreHard"
        case .heavy: return "GenreHeavy"
        case .doom: return "GenreDoom"
        case .thrash: return "GenreThrash"
        case .black: return "GenreBlack"
        case .death: return "GenreDeath"
        case .brutal: return "GenreBrutal"
        }
    }

    static func name(_ value: String) -> String { find(value)?.title ?? value }

    static func find(_ value: String) -> Genre? {
        let key = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch key {
        case "рок": return .rock
        case "хардкор", "хард кор", "хардкор-панк", "hardcore punk", "hard core": return .hardcore
        case "хеви-метал": return .heavy
        case "дум-метал": return .doom
        case "трэш-метал": return .thrash
        case "блэк-метал": return .black
        case "дэт-метал": return .death
        case "брутал-дэт": return .brutal
        default: return allCases.first { genre in genre.rawValue.lowercased() == key }
        }
    }
}
