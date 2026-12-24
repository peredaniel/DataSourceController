//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options _: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let catalog = Catalog.load()
        let navigationController = UINavigationController(rootViewController: MenuViewController(catalog: catalog))
        navigationController.navigationBar.prefersLargeTitles = true
        #if DEBUG
            openScreenFromLaunchArguments(in: navigationController, catalog: catalog)
        #endif

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = navigationController
        window.makeKeyAndVisible()
        self.window = window
    }
}

#if DEBUG
    private extension SceneDelegate {
        /// Opens a screen directly, for screenshots: `-screen catalog|grid|comparison|detail`.
        /// `-favorites` marks a few products as favorites first.
        func openScreenFromLaunchArguments(in navigationController: UINavigationController, catalog: Catalog) {
            let defaults = UserDefaults.standard
            if defaults.bool(forKey: "favorites") {
                for product in catalog.products where product.name.hasSuffix("XS") || product.name == "iPad Air" {
                    catalog.toggleFavorite(product)
                }
            }
            let screen: UIViewController? = switch defaults.string(forKey: "screen") {
            case "catalog": CatalogViewController(catalog: catalog)
            case "grid": GridViewController(catalog: catalog)
            case "comparison": ComparisonViewController(catalog: catalog)
            case "detail": catalog.products.first.map { ProductDetailViewController(product: $0, catalog: catalog) }
            default: nil
            }
            if let screen {
                navigationController.pushViewController(screen, animated: false)
            }
        }
    }
#endif
