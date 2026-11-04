// Replays a labeled probe CSV through the Swift Detector and prints the same score line
// as probe/detect_hold.py, so the two can be diffed.
// Build: swiftc -parse-as-library Sources/Detector.swift Tests/replay.swift -o build/replay
import Foundation

@main
struct Replay {
    static func main() throws {
        let args = CommandLine.arguments
        let path = args.count > 1 ? args[1] : "probe/run1.csv"
        var params = DetectorParams()
        if args.count > 2, let thr = Double(args[2]) { params.threshold = thr }

        var t: [Double] = [], lab: [String] = []
        var detector = Detector(params: params)
        var toggles: [(Int, String)] = []
        var down = false
        var t0: Double?
        for line in try String(contentsOfFile: path, encoding: .utf8).split(separator: "\n").dropFirst() {
            let c = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            let ts = Double(c[0])!
            let base = t0 ?? ts
            t0 = base
            t.append(ts - base)
            lab.append(c[1])
            if detector.feed(t: ts - base, ax: Double(c[10])!, ay: Double(c[11])!, az: Double(c[12])!) {
                down.toggle()
                toggles.append((t.count - 1, down ? "down" : "up"))
            }
        }

        func owner(_ i: Int) -> String {
            var j = i
            while j > 0 && lab[j] == "rest" { j -= 1 }
            return lab[j]
        }
        var per: [String: [String]] = [:]
        for (i, kind) in toggles { per[owner(i), default: []].append(kind) }

        var order: [String] = [], score: [String: (Int, Int)] = [:]
        var seen = Set<String>()
        for l in lab where !seen.contains(l) && l != "rest" && l != "end" {
            seen.insert(l)
            let g = String(l.reversed().drop { $0.isNumber }.reversed())
            let got = per[l] ?? []
            let good: Bool
            switch g {
            case "hold": good = got == ["down", "up"]
            case "tap", "dtap": good = got.count == 1
            default: good = got.isEmpty
            }
            if score[g] == nil { order.append(g) }
            let s = score[g] ?? (0, 0)
            score[g] = (s.0 + (good ? 1 : 0), s.1 + 1)
        }
        print(order.map { "\($0) \(score[$0]!.0)/\(score[$0]!.1)" }.joined(separator: "  "))
    }
}
