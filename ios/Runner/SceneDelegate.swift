import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    // AppDelegate の window は nil のままなので、PiP にはシーンの window を渡す
    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
          let window = self.window else { return }
    appDelegate.attachPiP(window: window)
    appDelegate.pipManager?.appDidBecomeActive()
  }

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    // アプリから離れ始めた: autoPiP が有効なら PiP を開始（戻ったら閉じる）
    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
    appDelegate.pipManager?.appWillResignActive()
  }
}
