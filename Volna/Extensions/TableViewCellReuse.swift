import UIKit

extension UITableView {
    func register(_ type: UITableViewCell.Type) {
        register(type, forCellReuseIdentifier: String(describing: type))
    }

    func dequeue<Cell: UITableViewCell>(_ type: Cell.Type, for indexPath: IndexPath) -> Cell {
        let id = String(describing: type)
        guard let cell = dequeueReusableCell(withIdentifier: id, for: indexPath) as? Cell else {
            preconditionFailure(String(localized: "Check cell registration for ") + id)
        }
        return cell
    }
}
