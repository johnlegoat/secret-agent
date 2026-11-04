# Backtest the hold detector on a labeled probe CSV. Mirrors Sources/Detector.swift.
# Every jolt toggles the key: press = key down, release = key up.
# Usage: python3 probe/detect_hold.py probe/run1.csv [threshold]
import csv, sys, numpy as np
from collections import defaultdict

path = sys.argv[1]
THR = float(sys.argv[2]) if len(sys.argv) > 2 else 0.17
ACTIVE, BURST_END, SETTLE = 0.06, 0.10, 2.0

rows = list(csv.DictReader(open(path)))
t = np.array([float(r['t']) for r in rows]); t -= t[0]
lab = [r['label'] for r in rows]
acc = np.array([[float(r[k]) for k in ('ax', 'ay', 'az')] for r in rows])
jerk = np.r_[0, np.linalg.norm(np.diff(acc, axis=0), axis=1)]

toggles, down, in_burst, last_active = [], False, False, 0.0
for i in range(len(t)):
    if t[i] < SETTLE: continue
    if in_burst:
        if jerk[i] > ACTIVE: last_active = t[i]
        if t[i] - last_active > BURST_END: in_burst = False
        continue
    if jerk[i] > THR:
        down = not down
        toggles.append((i, 'down' if down else 'up'))
        in_burst, last_active = True, t[i]

def owner(i):  # a rest window belongs to the gesture before it (release, late reaction)
    while i > 0 and lab[i] == 'rest': i -= 1
    return lab[i]

per = defaultdict(list)
for i, kind in toggles: per[owner(i)].append(kind)
score = defaultdict(lambda: [0, 0])
for l in dict.fromkeys(lab):
    if l in ('rest', 'end'): continue
    g, got = l.rstrip('0123456789'), per.get(l, [])
    if g == 'hold': good = got == ['down', 'up']   # pressed, then released
    elif g in ('tap', 'dtap'): good = len(got) == 1  # one toggle
    else: good = got == []                          # no touching: nothing should fire
    score[g][0] += good; score[g][1] += 1
print('  '.join(f"{g} {ok}/{n}" for g, (ok, n) in score.items()))
