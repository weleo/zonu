"""Pass the scratch root printed by proof.py --benchmark. Measure A/A noise before comparing A/B."""
import json
from pathlib import Path
import random
from statistics import median, quantiles
import subprocess as sp
import sys

root = Path(sys.argv[1]).resolve()
if root.parent != Path('/private/tmp') or not root.name.startswith('zonu-proof-'):
    raise ValueError('Expected the scratch root from proof.py --benchmark')
sp.run(['swiftc', Path(__file__).with_name('watch.swift'), '-o', root / 'watch'], check=True)
rng = random.Random(17)


def once(mode):
    if sp.run(['pgrep', '-f', r'^([^ ]*/)?((ba|z)?sh +)?([^ ]*/)?speed[.]sh( |$)'], stdout=sp.DEVNULL).returncode == 0:
        raise RuntimeError('Speed measurement in progress')
    return list(map(float, sp.check_output([root / 'watch', root, mode]).split()))


def pairs(name, second, n):
    rows = []
    for _ in range(n):
        order = [0, 1]
        rng.shuffle(order)
        pair = [None, None]
        for i in order:
            pair[i] = once(second if i else 'without')
        rows.append(pair)
        (root / (name + '.json')).write_text(json.dumps(rows))
    print(name, n, 'pairs')
    for i in (0, 1):
        times = [row[i][0] for row in rows]
        print('  median %.2f ms, p95 %.2f ms, quit median %.2f ms' %
              (median(times), quantiles(times, n=20, method='inclusive')[18], median(row[i][1] for row in rows)))
    diffs = [b[0] - a[0] for a, b in rows]
    limits = quantiles([median(rng.choices(diffs, k=n)) for _ in range(5000)], n=40)
    print('  paired median %.2f ms, median absolute difference %.2f ms, bootstrap 95%% interval %.2f to %.2f ms' %
          (median(diffs), median(map(abs, diffs)), limits[0], limits[-1]), flush=True)


for mode in ['without', 'with'] * 2:
    once(mode)
pairs('noise', 'without', 24)
pairs('comparison', 'with', 50)
