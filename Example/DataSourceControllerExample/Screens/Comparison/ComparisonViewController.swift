//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import SwiftUI
import UIKit

/// The same list built with DataSourceController and with SwiftUI, side by side. Both read the
/// same `Catalog`, so tapping a product in either list updates both.
final class ComparisonViewController: UIViewController {
    private let catalog: Catalog
    private let stack = UIStackView()

    init(catalog: Catalog) {
        self.catalog = catalog
        super.init(nibName: nil, bundle: nil)
        title = "UIKit and SwiftUI"
        navigationItem.largeTitleDisplayMode = .never
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground

        stack.distribution = .fillEqually
        stack.spacing = 1
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        addPane(titled: "UIKit + DataSourceController", UIKitCatalogViewController(catalog: catalog))
        addPane(titled: "SwiftUI", UIHostingController(rootView: SwiftUICatalogList(catalog: catalog)))

        updateAxis()
        registerForTraitChanges([UITraitHorizontalSizeClass.self]) { (self: Self, _) in
            self.updateAxis()
        }
    }

    /// Side by side when there's room, stacked otherwise.
    private func updateAxis() {
        stack.axis = traitCollection.horizontalSizeClass == .regular ? .horizontal : .vertical
    }

    private func addPane(titled title: String, _ child: UIViewController) {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .footnote).withTraits(.traitBold)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.setContentHuggingPriority(.required, for: .vertical)

        addChild(child)
        child.view.setContentHuggingPriority(.defaultLow, for: .vertical)
        child.view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        let pane = UIStackView(arrangedSubviews: [label, child.view])
        pane.axis = .vertical
        pane.spacing = 4
        pane.backgroundColor = .systemGroupedBackground
        stack.addArrangedSubview(pane)
        child.didMove(toParent: self)
    }
}

private extension UIFont {
    func withTraits(_ traits: UIFontDescriptor.SymbolicTraits) -> UIFont {
        guard let descriptor = fontDescriptor.withSymbolicTraits(traits) else { return self }
        return UIFont(descriptor: descriptor, size: 0)
    }
}
