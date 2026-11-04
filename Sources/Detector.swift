import Foundation

/// Tunable detector settings. Units: jerk in g per sample, times in seconds.
struct DetectorParams {
    var threshold = 0.17   // jerk that counts as a press or a release of the earbud
    var activeLevel = 0.06 // a burst stays alive while jerk is above this
    var burstEnd = 0.10    // a burst is over after this long below activeLevel
    var settle = 2.0       // ignore the first seconds after connect (putting the AirPods in)
}

/// Streaming jolt detector over CMHeadphoneMotionManager userAcceleration.
/// The IMU cannot feel steady pressure, only the jolt of pressing and the jolt of letting go,
/// so a hold shows up as two jolts. Pure: feed it samples with time rebased to the connect.
struct Detector {
    var params = DetectorParams()

    private var prev: (Double, Double, Double)?
    private var inBurst = false
    private var lastActive = 0.0

    init(params: DetectorParams = DetectorParams()) { self.params = params }

    mutating func reset() {
        prev = nil
        inBurst = false
    }

    /// Returns true when a jolt starts at this sample.
    mutating func feed(t: Double, ax: Double, ay: Double, az: Double) -> Bool {
        var jerk = 0.0
        if let (px, py, pz) = prev {
            let dx = ax - px, dy = ay - py, dz = az - pz
            jerk = (dx * dx + dy * dy + dz * dz).squareRoot()
        }
        prev = (ax, ay, az)
        if t < params.settle { return false }

        if inBurst {
            if jerk > params.activeLevel { lastActive = t }
            if t - lastActive > params.burstEnd { inBurst = false }
            return false
        }
        if jerk > params.threshold {
            inBurst = true
            lastActive = t
            return true
        }
        return false
    }
}
