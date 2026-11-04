// Feasibility probe: can the AirPods IMU feel a press / double tap on the bud head?
// Streams CMHeadphoneMotionManager data to a labeled CSV while guiding you through gestures.
import CoreMotion
import Foundation

setvbuf(stdout, nil, _IONBF, 0)

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "probe.csv"
FileManager.default.createFile(atPath: outPath, contents: nil)
let out = FileHandle(forWritingAtPath: outPath)!
out.write("t,label,sensor,qx,qy,qz,qw,rx,ry,rz,ax,ay,az,gx,gy,gz\n".data(using: .utf8)!)

let lock = NSLock()
var label = "wait"
var samples = 0
var sensor = "?"
func setLabel(_ l: String) { lock.lock(); label = l; lock.unlock() }

func cue(_ sound: String) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/afplay")
    p.arguments = ["/System/Library/Sounds/\(sound).aiff"]
    try? p.run()
}

class Delegate: NSObject, CMHeadphoneMotionManagerDelegate {
    func headphoneMotionManagerDidConnect(_ m: CMHeadphoneMotionManager) { print("[connected]") }
    func headphoneMotionManagerDidDisconnect(_ m: CMHeadphoneMotionManager) { print("[disconnected]") }
}

let manager = CMHeadphoneMotionManager()
let delegate = Delegate()
manager.delegate = delegate
print("auth status: \(CMHeadphoneMotionManager.authorizationStatus().rawValue)  available: \(manager.isDeviceMotionAvailable)")

let queue = OperationQueue()
queue.maxConcurrentOperationCount = 1
manager.startDeviceMotionUpdates(to: queue) { m, err in
    if let err { print("error: \(err)"); return }
    guard let m else { return }
    let s: String
    switch m.sensorLocation {
    case .headphoneLeft: s = "L"
    case .headphoneRight: s = "R"
    default: s = "D"
    }
    lock.lock(); let l = label; samples += 1; sensor = s; lock.unlock()
    let q = m.attitude.quaternion, r = m.rotationRate, a = m.userAcceleration, g = m.gravity
    let row = String(format: "%.4f,%@,%@,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f\n",
                     m.timestamp, l, s, q.x, q.y, q.z, q.w, r.x, r.y, r.z, a.x, a.y, a.z, g.x, g.y, g.z)
    out.write(row.data(using: .utf8)!)
}

func step(_ l: String, _ msg: String, _ seconds: Double, _ sound: String? = nil) {
    setLabel(l)
    if let sound { cue(sound) }
    print(msg)
    Thread.sleep(forTimeInterval: seconds)
}

Thread.detachNewThread {
    print("Put the AirPods in your ears. Waiting for motion data...")
    let deadline = Date().addingTimeInterval(20)
    while samples == 0 && Date() < deadline { Thread.sleep(forTimeInterval: 0.2) }
    if samples == 0 { print("No motion data after 20s. Are AirPods in your ears?"); exit(1) }

    let side = sensor == "L" ? "LEFT" : sensor == "R" ? "RIGHT" : "either"
    print("\nData is coming from the \(side) AirPod -> do every gesture on the \(side) one, on the spot you circled.")
    print("Tink = do it now, Pop = stop. Keep your head still unless told otherwise.\n")
    Thread.sleep(forTimeInterval: 3)

    step("still", "1/3  Stay still (5s)", 5)
    let t0 = Date(); let n0 = samples
    for i in 1...10 {
        step("tap\(i)", "2/3  TAP #\(i): one firm tap", 2, "Tink")
        step("rest", "     rest", 2.5)
    }
    let hz = Double(samples - n0) / Date().timeIntervalSince(t0)
    print("\n3/3  Real life. Do NOT touch the AirPods during this part.")
    step("typing", "     Type on your keyboard normally (12s)", 12, "Tink")
    step("talking", "     Talk out loud: read anything on screen (10s)", 10, "Tink")
    step("chewing", "     Drink, swallow, chew, yawn (10s)", 10, "Tink")
    step("face", "     Touch your face, hair, glasses, scratch your head (10s)", 10, "Tink")
    step("move", "     Move your head: look around, nod, turn quickly (10s)", 10, "Tink")
    setLabel("end"); cue("Pop")
    Thread.sleep(forTimeInterval: 0.5)
    print(String(format: "\nDone. %d samples, ~%.0f Hz. Saved to %@", samples, hz, outPath))
    exit(0)
}

RunLoop.main.run()
