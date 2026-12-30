"""Run only beside the lab bundles. Use Python 3, no packages."""
import csv, ctypes, hashlib, json, os, statistics, subprocess, time
from pathlib import Path

clock = ctypes.CDLL(None).clock_gettime_nsec_np
clock.restype = ctypes.c_uint64
visible = ctypes.CDLL('./visible.dylib').visible
visible.restype = ctypes.c_uint64
root = Path.cwd()
home = root / 'home'
book = home / 'zonu.json'
app = root / 'IconLab.app'
next_build = root / 'ready-2'
env = dict(os.environ, ZONU_HOME=str(home), ZONU_NIGHTLY_HOME=str(root / 'night'), LAB_TIME='1')
env.pop('LAB_TOUR', None)
assert home.is_dir() and not home.is_symlink() and not book.is_symlink() and not book.exists()

def verify(path):
    subprocess.run(['codesign', '--verify', '--strict', '--deep', path], check=True)
    return {str(f.relative_to(path)):hashlib.sha256(f.read_bytes()).hexdigest()
            for f in sorted(path.rglob('*')) if f.is_file()}

def run(path, expected):
    binary = path / 'Contents/MacOS/probe'
    start = clock(8)  # CLOCK_UPTIME_RAW
    with subprocess.Popen([binary], env=env, stdout=subprocess.PIPE) as p:
        try:
            seen = visible(p.pid)
            output = p.communicate(timeout=15)[0].decode()
        finally:
            if p.poll() is None: p.terminate()
        assert p.returncode == 0, output
    before, queued, applying, done, choice, badge = output.split()
    assert int(choice) == expected and seen > start, output
    return tuple(t / 1e6 for t in (seen-start, int(queued)-start, int(queued)-int(before),
                                     int(done)-int(applying), int(done)-start))

old, new = verify(app), verify(next_build)
print('First launch', run(app, 0), flush=True)
# Make a real starter book by choosing Blue via the same update and save path as the picker.
tour = {**env, 'LAB_TOUR': '1'}
del tour['LAB_TIME']
with subprocess.Popen([app / 'Contents/MacOS/probe'], env=tour, stdout=subprocess.PIPE) as p:
    try:
        for label, want in [('initial', 0), ('blue', 1), ('about', 1), ('reset', 0)]:
            p.stdout.readline()
            line = p.stdout.readline().decode().strip()
            assert int(line.split()[2]) == want, line
            time.sleep(0.7)
            print(label, line, flush=True)
            if label == 'blue':
                selected = book.read_bytes()
                assert json.loads(selected)['prefs']['dock_icon'] == 1
            if Path('inspect').exists():
                subprocess.run(['./inspect', label, str(p.pid)], check=True)
        assert p.wait(timeout=8) == 0
    finally:
        if p.poll() is None: p.terminate()
assert json.loads(book.read_bytes())['prefs']['dock_icon'] == 0
assert verify(app) == old
book.write_bytes(selected)
print('Stored', run(app, 1), flush=True)
(root / 'Moved').mkdir()
moved = root / 'Moved/IconLab.app'
assert not moved.exists()
app.rename(moved)
print('Moved', run(moved, 1), flush=True)
moved.rename(app)
# Darwin RENAME_SWAP, same-volume directory exchange. No fallback.
assert ctypes.CDLL(None).renamex_np(bytes(app), bytes(next_build), 2) == 0
assert verify(app) == new and verify(next_build) == old
print('Swapped', run(app, 1), flush=True)
data = json.loads(selected)
data['prefs'].pop('dock_icon')
without = json.dumps(data, separators=(',', ':')).encode()
data['prefs']['dock_icon'] = 1
with_blue = json.dumps(data, separators=(',', ':')).encode()
rows = []
for block in range(16):
    for choice in (0, 1, 1, 0):
        book.write_bytes(with_blue if choice else without)
        result = run(app, choice)
        if block: rows.append((block, choice, *result))
        time.sleep(.25)
with open('times.csv', 'x') as f:
    w = csv.writer(f, lineterminator='\n')
    w.writerow(('block', 'blue', 'visible_ms', 'ready_ms', 'schedule_ms', 'setter_ms', 'through_apply_ms'))
    w.writerows(rows)
for choice in (0, 1):
    print(choice, [statistics.median(row[j] for row in rows if row[1] == choice) for j in range(2, 7)])
assert verify(app) == new and verify(next_build) == old
