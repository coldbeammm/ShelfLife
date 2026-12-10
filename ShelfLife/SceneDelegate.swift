import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = makeTabBarController()
        window.makeKeyAndVisible()
        self.window = window
    }

    private func makeTabBarController() -> UITabBarController {
        let tabBar = UITabBarController()
        tabBar.viewControllers = [
            makeTab(SearchViewController(), title: "Search",   icon: "magnifyingglass"),
            makeTab(ShelfViewController(),  title: "My Shelf", icon: "books.vertical"),
            makeTab(GoalViewController(),   title: "Goal",     icon: "target")
        ]
        return tabBar
    }

    private func makeTab(_ viewController: UIViewController,
                         title: String,
                         icon: String) -> UINavigationController {
        viewController.title = title
        let nav = UINavigationController(rootViewController: viewController)
        nav.tabBarItem = UITabBarItem(title: title,
                                      image: UIImage(systemName: icon),
                                      selectedImage: nil)
        nav.navigationBar.prefersLargeTitles = true
        return nav
    }
}
