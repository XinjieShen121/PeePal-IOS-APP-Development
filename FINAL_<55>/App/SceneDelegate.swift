import Combine
import SwiftUI
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var welcome: UIWindow?
    private var welcomeEnds: AnyCancellable?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let service: RestroomService = DemoService.isOn ? DemoService() : FirebaseService()
        let model = AppModel(service: service)
        AppModel.current = model
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UIHostingController(rootView: HomeScreen().environmentObject(model))
        window.makeKeyAndVisible()
        self.window = window
        showWelcome(over: windowScene, model: model)
    }

    /// Its own window, because the panel is a sheet and would sit on top of anything in HomeScreen
    private func showWelcome(over scene: UIWindowScene, model: AppModel) {
        guard !UIAccessibility.isVoiceOverRunning else { return model.endWelcome() }
        let welcome = UIWindow(windowScene: scene)
        welcome.windowLevel = .normal + 1
        welcome.rootViewController = WelcomeScreen(finish: model.endWelcome)
        welcome.isHidden = false
        self.welcome = welcome
        welcomeEnds = model.$isWelcoming.first { !$0 }.sink { [weak self] _ in
            self?.welcome?.isHidden = true
            self?.welcome = nil
        }
    }
}
