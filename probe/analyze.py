import csv, sys, math
import numpy as np
rows = list(csv.DictReader(open(sys.argv[1])))
t = np.array([float(r['t']) for r in rows]); t -= t[0]
lab = [r['label'] for r in rows]
f = lambda k: np.array([float(r[k]) for r in rows])
acc = np.stack([f('ax'), f('ay'), f('az')], 1)
rot = np.stack([f('rx'), f('ry'), f('rz')], 1)
am = np.linalg.norm(acc, axis=1)
rm = np.linalg.norm(rot, axis=1)
# jerk: diff of accel vector
jerk = np.r_[0, np.linalg.norm(np.diff(acc, axis=0), axis=1)]
# segments
segs = []
start = 0
for i in range(1, len(lab) + 1):
    if i == len(lab) or lab[i] != lab[start]:
        segs.append((lab[start], start, i)); start = i
print(f"{'label':8} {'t0':>6} {'dur':>5} | {'acc_max':>7} {'acc_p95':>7} | {'jerk_max':>8} | {'rot_max':>7} {'rot_med':>7}")
for l, a, b in segs:
    sl = slice(a, b)
    print(f"{l:8} {t[a]:6.1f} {t[b-1]-t[a]:5.1f} | {am[sl].max():7.3f} {np.percentile(am[sl],95):7.3f} | {jerk[sl].max():8.3f} | {rm[sl].max():7.3f} {np.median(rm[sl]):7.3f}")
