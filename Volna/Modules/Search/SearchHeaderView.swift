import SnapKit
import UIKit

final class SearchHeaderView: UIView {
    let field: UISearchBar = {
        let bar = UISearchBar()
        bar.placeholder = String(localized: "Track, band, album or genre")
        bar.searchBarStyle = .minimal
        bar.autocapitalizationType = .none
        return bar
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(field)
        field.snp.makeConstraints { make in make.edges.equalToSuperview().inset(UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)) }
    }

    required init?(coder: NSCoder) { nil }
}
