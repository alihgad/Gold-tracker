import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
    private var shield: UIView?

    override func sceneWillResignActive(_ scene: UIScene) {
        if let host = (scene as? UIWindowScene)?.windows.first(where: { $0.isKeyWindow }), shield == nil {
            let cover = UIView(frame: host.bounds)
            cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            cover.backgroundColor = .systemBackground
            host.addSubview(cover)
            shield = cover
        }
        super.sceneWillResignActive(scene)
    }

    override func sceneDidBecomeActive(_ scene: UIScene) {
        super.sceneDidBecomeActive(scene)
        shield?.removeFromSuperview()
        shield = nil
    }
}
