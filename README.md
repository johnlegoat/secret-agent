<p align="center"><img src="assets/logo.png" width="160" alt="secret-agent icon"></p>

<h1 align="center">secret-agent</h1>

<p align="center">Tap your AirPod to talk. Tap again to stop.</p>

<p align="center"><img src="assets/demo.gif" width="760" alt="Tap the AirPod, talk, tap again, and the words get typed"><br><a href="assets/demo.mp4">Watch in full quality</a></p>

secret-agent is a tiny macOS menu bar app that turns a tap on your AirPod into `fn`. The first tap presses `fn`, the next tap lets it go. It was made for dictation with [Handy](https://github.com/cjpais/Handy) (push-to-talk on `fn`), but works with anything that listens for a held key.

There is no button where you press. secret-agent uses the AirPods motion sensor instead.

## How it works

AirPods with head tracking stream their motion to macOS (`CMHeadphoneMotionManager`, about 50 samples per second). A tap on the earbud makes a small, sharp jolt. Head movement is smooth, a tap is not.

secret-agent watches for those jolts:

- first tap: `fn` down, Handy starts listening
- next tap: `fn` up, Handy types what you said

The sensor cannot feel steady pressure, only sudden jolts, so each tap toggles the key.

It turns on by itself when your AirPods connect and off when they disconnect. Nothing leaves your Mac: no network, no logging, motion data stays in memory.

## Status

Early and experimental. Tested on AirPods Pro (1st gen) with macOS 26.

In the first recorded test, 5 of 6 taps were caught, and normal head movement caused no false triggers. The menu bar icon turns into a microphone while `fn` is down, so you always know which state you are in. If a tap is missed, tap again. The key is also released after 60 seconds no matter what.

Only one earbud streams motion at a time. The menu shows which one (`Listening · L` or `R`). Tap that one.

## Install

Needs macOS 14 or later, Xcode Command Line Tools, and AirPods with spatial audio head tracking.

```sh
git clone https://github.com/johnlegoat/secret-agent.git
cd secret-agent
./build.sh
open build/SecretAgent.app
```

macOS asks for Accessibility permission the first time (System Settings → Privacy & Security → Accessibility). secret-agent needs it to send the key. After a rebuild you may need to remove and re-add it.

### With Handy

In Handy, set the Transcribe shortcut to `fn` and the activation to push-to-talk. Tap the AirPod, speak, tap again.

## Menu

- **Key:** `fn` (default), Right ⌥, Right ⌘, Right ⌃, F18, F19
- **Sensitivity:** Low, Medium (default), High. Raise it if taps are missed, lower it if it fires on its own.
- **Launch at login**

## Tuning the detector

The detector is about 50 lines in `Sources/Detector.swift`. To improve it with real data:

```sh
cd probe
swiftc -O probe.swift -o probe -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker Info.plist
./probe run1.csv                    # guided recording: taps, then typing, talking, moving
python3 detect_hold.py run1.csv     # score the detector on your recording
```

`Tests/replay.swift` runs the same recording through the Swift detector, so both can be compared:

```sh
swiftc -parse-as-library Sources/Detector.swift Tests/replay.swift -o build/replay
build/replay probe/run1.csv
```

Pull requests are welcome, especially results from other AirPods models.

## License

MIT
