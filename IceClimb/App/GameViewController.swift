import UIKit
import SpriteKit

final class GameViewController: UIViewController {
    private var skView: SKView {
        // Safe because loadView creates an SKView.
        return view as! SKView
    }

    override func loadView() {
        let view = SKView(frame: UIScreen.main.bounds)
        view.isMultipleTouchEnabled = true
        view.ignoresSiblingOrder = true
        view.preferredFramesPerSecond = 60
        view.showsFPS = false
        view.showsNodeCount = false
        self.view = view
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        WinterAudio.shared.prepare()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if skView.scene == nil {
            let scene = GarageScene(size: skView.bounds.size)
            scene.scaleMode = .resizeFill
            skView.presentScene(scene)
        }
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return [.landscapeLeft, .landscapeRight]
    }

    override var prefersStatusBarHidden: Bool {
        return true
    }

    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        return [.bottom, .left, .right]
    }
}
