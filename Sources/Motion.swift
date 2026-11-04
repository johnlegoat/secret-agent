import CoreMotion
import Foundation

/// AirPods motion stream. Active while the headphones are connected and in the ears.
final class Motion: NSObject, CMHeadphoneMotionManagerDelegate {
    var onConnect: (() -> Void)?
    var onDisconnect: (() -> Void)?
    var onSample: ((CMDeviceMotion) -> Void)?

    private let manager = CMHeadphoneMotionManager()

    func start() {
        manager.delegate = self
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            if let motion { self?.onSample?(motion) }
        }
    }

    func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        DispatchQueue.main.async { self.onConnect?() }
    }

    func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) {
        DispatchQueue.main.async { self.onDisconnect?() }
    }
}
