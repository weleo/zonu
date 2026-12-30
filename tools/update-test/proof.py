#!/usr/bin/env python3
"""Run on a logged-in Mac. Use only scratch apps, ad hoc signatures and a local feed."""
import copy
import errno
import fcntl
import hashlib
import http.server
import json
import os
from pathlib import Path
import shutil
import signal
import stat
import subprocess as sp
import sys
import tempfile
import threading
import time
from contextlib import contextmanager

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import CHANNELS, HERE, prepare, version


def until(condition, label, seconds=8):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if condition():
            return
        time.sleep(.01)
    raise AssertionError(f'timeout waiting for {label}')


def alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except ProcessLookupError:
        return False


def files(path):
    return {p.relative_to(path): hashlib.sha256(p.read_bytes()).hexdigest() for p in path.rglob('*') if p.is_file()}


def flip(data):
    return data[:-1] + bytes([data[-1] ^ 1])


def cleanup(root):
    # An assertion can interrupt a run between launching the app and clicking Quit.
    # Match both the recorded PID and the exact scratch executable before sending a signal.
    if not (root / 'pids').exists():
        return
    for pid in map(int, (root / 'pids').read_text().split()):
        if not alive(pid):
            continue
        command = sp.run(['ps', '-p', str(pid), '-o', 'comm='], capture_output=True, text=True).stdout.strip()
        if command.startswith(str(root) + '/') and command.endswith(('/Contents/MacOS/zonu', '/Contents/MacOS/zonu-nightly')):
            os.kill(pid, signal.SIGKILL)
            until(lambda: not alive(pid), 'scratch process to exit')


class Server(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        server = self.server
        server.log.append(self.path)
        h = self.headers
        if (h['User-Agent'] != 'Zonu' or h['Accept-Language'] != 'en' or h['Cookie'] or h['Authorization']):
            server.private = False
        is_feed = self.path == server.feed_path
        if is_feed:
            server.staged_at_request.append(server.staged.exists())
        if not is_feed and self.path != server.archive_path:
            self.send_error(404)
            return
        if server.mode == 'redirect':
            self.send_response(302)
            self.send_header('Location', '/other')
            self.end_headers()
            return
        data = server.feed if is_feed else server.archive
        self.send_response(200)
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Set-Cookie', 'discard=yes; Path=/')
        self.end_headers()
        if not is_feed and server.mode == 'interrupt':
            data = data[:len(data) // 2]
        try:
            self.wfile.write(data)
        except (ConnectionResetError, BrokenPipeError):
            pass


@contextmanager
def mount(root, image):
    point = root / 'volume'
    point.mkdir(exist_ok=True)
    sp.run(['hdiutil', 'attach', '-quiet', '-nobrowse', '-noautoopen', '-mountpoint', point, image], check=True)
    try:
        assert point.stat().st_dev != root.stat().st_dev
        yield point
    finally:
        cleanup(root)
        sp.run(['hdiutil', 'detach', '-quiet', point], check=True)


class Run:
    def __init__(self, root, ident, channel, server, signer):
        self.root, self.s, self.signer = root, server, signer
        self.channel = channel
        self.key = 2 * CHANNELS.index(channel)
        self.name = 'Zonu.app' if channel == 'stable' else 'Zonu Nightly.app'
        self.old, self.new = [root / (channel + str(n)) / self.name for n in (1, 2)]
        self.identifier = ident + ('.nightly' if self.key else '')
        self.state = root / 'Library/Application Support' / self.identifier / 'Updates'
        self.where = root / 'run'
        self.where.mkdir(exist_ok=True)
        self.app = self.where / self.name
        self.books = {c: files(root / c) for c in CHANNELS}
        self.bundles = [files(self.old), files(self.new)]
        box = Path(tempfile.mkdtemp(dir=root))
        shutil.copytree(self.new, box / 'app')
        self.good, metadata = self.archive(box)
        filename = self.name[:-4].replace(' ', '-') + '-' + version(channel, 2).replace('+', '-') + '.aar'
        server.feed_path = f'/updates/{channel}.txt'
        server.archive_path = '/downloads/' + filename
        offer = dict(build=2, version=version(channel, 2), macos='15.0', url='https://zo.nu' + server.archive_path,
                     **metadata)
        now = int(time.time())
        self.payload = dict(schema=1, channel=channel, id=self.identifier,
                            issued=now, expires=now + 60 * 86400, withdrawn=[], offer=offer)

    @staticmethod
    def archive(box):
        blob = sp.check_output(['aa', 'archive', '-D', box / 'app', '-a', 'lzfse', '-exclude-field', 'uid,gid,acl,xat,flg'])
        nodes = list(box.rglob('*'))
        return blob, dict(size=len(blob), sha256=hashlib.sha256(blob).hexdigest(), entries=len(nodes),
                          unpacked=sum(p.stat().st_size for p in nodes if p.is_file()))

    def sign(self, key=None, **changes):
        body = copy.deepcopy(self.payload)
        for field, value in changes.items():
            if field in body:
                body[field] = value
            else:
                body['offer'][field] = value
        text = json.dumps(body, separators=(',', ':'))
        print(str(self.key if key is None else key) + text, file=self.signer.stdin, flush=True)
        self.s.feed = (self.signer.stdout.readline() + text + '\n').encode()

    def reset(self):
        if self.state.exists():
            shutil.rmtree(self.state)
        if self.app.exists():
            shutil.rmtree(self.app)
        shutil.copytree(self.old, self.app)
        self.s.mode, self.s.archive = '', self.good
        self.sign()

    def marker(self, name):
        until((self.root / name).exists, name)

    def signal(self, name):
        (self.root / name).touch()

    def pids(self):
        path = self.root / 'pids'
        return list(map(int, path.read_text().split())) if path.exists() else []

    def start(self, path=None, kill=None, hold_backup=False):
        self.s.log = []
        self.s.staged, self.s.staged_at_request = self.state / 'ready-2', []
        for p in self.root.iterdir():
            if p.is_file() and '.' not in p.name and p.name not in ('signer', 'stall', 'edit'):
                p.unlink()
        if hold_backup:
            self.signal('hold')
        if kill:
            self.signal('kill-' + kill)
        disk = ['--env', 'PROOF_DISK=1'] if (self.root / 'volume/Library').is_dir() else []
        sp.run(['open', '-n', '-g', *disk, '--env', f'ZONU_HOME={self.root}/stable',
                '--env', f'ZONU_NIGHTLY_HOME={self.root}/nightly', path or self.app], check=True)
        self.marker('window')

    def quit(self):
        self.signal('quit')
        self.ended()

    def ended(self, timeout=8):
        pid = self.pids()[0]
        until(lambda: not alive(pid), 'old app to end', timeout)

    def verify(self, label, number=1, path=None):
        target = path or self.app
        assert files(target) == self.bundles[number - 1], label
        sp.run(['codesign', '--verify', '--strict', '--deep', target], check=True)
        for c in CHANNELS:
            assert files(self.root / c) == self.books[c], (label, c)
        assert not any(map(alive, self.pids())), label
        assert self.s.private, 'unexpected request headers'
        print('PASS', self.channel, label, flush=True)

    def restart(self, slow=False):
        (self.root / 'window').unlink()
        if slow:
            self.signal('late')
        self.signal('restart')
        self.ended(19)
        until(lambda: len(self.pids()) == 2, 'relaunch')
        if slow:
            assert (self.root / 'timeout').exists(), "did not exercise timeout"
            assert alive(self.pids()[1]) and files(self.app) == self.bundles[1]
            assert not json.loads((self.state / 'seen.json').read_bytes()).get('refused')
        self.marker('window')
        self.signal('quit')
        until(lambda: not alive(self.pids()[1]), 'new app to quit')

    def success(self):
        self.reset()
        home = self.root / self.channel
        shelf = home / ('Backups' if self.channel == 'stable' else 'Nightly Backups')
        part, finished = shelf / '.copy.part', shelf / 'copy-0.zonu'
        self.start(hold_backup=True)
        try:
            self.marker('copying')
            self.marker('ready')
            staged = part.read_bytes()
            assert staged.split(b'\n', 5)[5] == (home / 'zonu.json').read_bytes()
            self.signal('quit')
            self.marker('saved')
            # No updater timeout or exchange while the copier still owns the book.
            time.sleep(2.2)
            assert alive(self.pids()[0]) and files(self.app) == self.bundles[0]
            assert not (self.root / 'released').exists() and not (self.root / 'swap').exists()
            assert not finished.exists() and part.read_bytes() == staged
        finally:
            (self.root / 'hold').unlink(missing_ok=True)
        self.ended()
        sequence = [(self.root / p).stat().st_mtime_ns for p in ('saved', 'copied', 'released', 'swap')]
        assert sequence == sorted(sequence)
        assert not part.exists() and finished.read_bytes() == staged
        # Only the backup worker may add this exact file. All other book bytes stay pinned.
        self.books[self.channel][finished.relative_to(home)] = hashlib.sha256(staged).hexdigest()
        assert self.s.log == [self.s.feed_path, self.s.archive_path]
        self.verify('quit waits for the in-flight backup before exchanging the staged app', 2)
        self.verify('automatic install on quit', 2)
        self.start()
        self.quit()
        self.verify('new version opens the book', 2)
        self.reset()
        self.sign(key=self.key + 1)
        self.start()
        self.marker('ready')
        self.restart()
        self.verify('Restart to update from menu, recovery key', 2)

    def reject(self, label, fetch=False, decode=False):
        self.start()
        self.marker('checked')
        self.quit()
        assert self.s.log == [self.s.feed_path] + ([self.s.archive_path] if fetch else []), self.s.log
        assert (self.root / 'decode').exists() == decode
        assert not (self.state / 'ready-2').exists()
        self.verify(label)

    def attacks(self):
        self.reset()
        shutil.rmtree(self.app)
        shutil.copytree(self.new, self.app)
        self.sign(build=1, version='0.3.2', url='https://zo.nu/downloads/Zonu-0.3.2.aar')
        self.start()
        self.marker('checked')
        self.quit()
        assert self.s.log == [self.s.feed_path] and (self.root / 'record').exists()
        self.verify('lower build despite newer version', 2)
        for label, fields in [
            ('other key', dict(key=2)), ('other channel', dict(channel='nightly')),
            ('other bundle', dict(id='nu.zo.other')), ('withdrawn', dict(withdrawn=[2])),
            ('older version', dict(version='0.2.0', url='https://zo.nu/downloads/Zonu-0.2.0.aar')),
            ('same build', dict(build=1)), ('http', dict(url='http://zo.nu' + self.s.archive_path)),
            ('overflow', dict(build=2**64 - 1)),
        ]:
            self.reset()
            self.sign(**fields)
            self.reject(label)
        self.reset()
        self.s.feed = flip(self.s.feed)
        self.reject('changed feed')
        self.reset()
        self.s.mode = 'redirect'
        self.reject('redirect')
        self.reset()
        self.s.archive = flip(self.good)
        self.reject('changed archive', True)
        self.reset()
        self.s.mode = 'interrupt'
        self.reject('connection cut halfway', True)
        self.reset()
        box = Path(tempfile.mkdtemp(dir=self.root))
        shutil.copytree(self.root / 'nightly2/Zonu Nightly.app', box / 'app')
        self.s.archive, metadata = self.archive(box)
        self.sign(**metadata)
        self.reject('stable signature over the actual Nightly bundle', True, True)
        for field in ['entries', 'unpacked']:
            self.reset()
            self.sign(**{field: self.payload['offer'][field] - 1})
            self.reject('signed limit exceeded: ' + field, True, True)
        for name in ['signed feed', 'waiting app', 'stale confirmation']:
            self.reset()
            self.start()
            self.marker('ready')
            if name == 'waiting app':
                app = self.state / 'ready-2'
                (app / 'Contents/Resources/LICENSE').write_text('changed')
            else:
                path = self.state / 'seen.json'
                data = json.loads(path.read_text())
                if name == 'signed feed':
                    data['text'] += ' '
                else:
                    data['checked'] -= 26 * 3600 + 1
                path.write_text(json.dumps(data))
            self.quit()
            self.verify(name + ' rechecked on quit')
        self.reset()
        self.start(kill='ready')
        self.ended()
        assert (self.state / 'ready-2').exists()
        self.sign(issued=self.payload['issued'] + 1, withdrawn=[2], offer=None)
        self.reject('withdrawal while waiting')
        self.sign()
        self.reject('replayed old offer')
        self.sign(issued=self.payload['issued'] + 2)
        self.reject('newer feed drops a withdrawal')

    def manual(self):
        self.reset()
        self.state.mkdir(parents=True)
        setting = self.state / 'settings.json'
        setting.write_text('{"automatic":false,"changed":1}')
        self.start()
        self.signal('manual')
        self.marker('available')
        assert self.s.log == [self.s.feed_path]
        self.signal('approve')
        self.marker('ready')
        assert self.s.log == [self.s.feed_path, self.s.feed_path, self.s.archive_path]
        self.restart()
        self.verify('manual check waits for approval, then explicit restart', 2)
        self.reset()
        self.signal('stall')
        self.start()
        self.marker('stalled')
        self.signal('toggle')
        until(lambda: setting.exists() and not json.loads(setting.read_text())['automatic'], 'switch off')
        self.marker('resumed')
        assert not (self.state / 'ready-2').exists()
        self.signal('toggle')
        self.marker('ready')
        assert json.loads(setting.read_text())['automatic']
        self.quit()
        self.verify('switch off during download, then on again', 2)

    def interrupts(self):
        for point in ('place feed record tidy download unpack checksum decode extract block signature order sync '
                      'rename ready save recheck swap swapped installed launch launched').split():
            self.reset()
            self.start(kill=point)
            if point in ('save', 'recheck', 'swap', 'swapped', 'installed', 'launch', 'launched'):
                self.marker('ready')
                self.signal('restart' if point.startswith('launch') else 'quit')
            self.ended()
            assert not (self.root / ('kill-' + point)).exists(), point
            if point == 'launched':
                until(lambda: len(self.pids()) == 2, 'relaunched PID')
                self.signal('quit')
                until(lambda: not alive(self.pids()[1]), 'relaunched app to quit')
            after = point in ('swapped', 'installed', 'launch', 'launched')
            self.verify('SIGKILL at ' + point, 2 if after else 1)
            self.start()
            self.quit()
            assert files(self.app) in self.bundles
            for c in CHANNELS:
                assert files(self.root / c) == self.books[c]

    def places(self):
        def blocked(name, app=None):
            self.start(path=app)
            self.marker('checked')
            self.quit()
            assert not self.s.log
            self.verify(name, path=app)
        self.reset()
        self.where.chmod(0o555)
        try:
            blocked('no write permission')
        finally:
            self.where.chmod(0o755)
        translocated = self.root / 'AppTranslocation' / 'test' / 'd' / self.name
        shutil.copytree(self.old, translocated)
        blocked('translocation path (simulation)', translocated)
        with mount(self.root, self.old.parent / 'Zonu.dmg') as volume:
            assert os.statvfs(volume).f_flag & os.ST_RDONLY
            blocked('read-only mounted DMG', volume / self.name)
        image = self.root / 'full.dmg'
        sp.run(['hdiutil', 'create', '-quiet', '-size', '120m', '-fs', 'APFS', '-volname', 'Proof', image], check=True)
        with mount(self.root, image) as volume:
            app = volume / self.name
            shutil.copytree(self.old, app)
            # Mount a deliberately undersized volume. Fill only this disk image to ENOSPC.
            stats = os.statvfs(volume)
            assert stats.f_frsize * stats.f_blocks < 150 << 20
            (volume / self.state.relative_to(self.root)).mkdir(parents=True)
            blocked('200 MiB reserve', app)
            with (volume / 'filler').open('wb', buffering=0) as disk:
                for n in range(150):
                    try:
                        disk.write(b'x' * (1 << 20))
                    except OSError as e:
                        assert e.errno == errno.ENOSPC
                        break
                else:
                    raise AssertionError('disk did not fill')
            blocked('full scratch volume', app)

    def recovery(self):
        seen, ready = self.state / 'seen.json', self.state / 'ready-2'
        for damage in ('malformed receipt', 'retired signing key'):
            self.reset()
            shutil.copytree(self.new, ready)
            if damage == 'malformed receipt':
                seen.write_text('{')
            else:
                # Borrow a disposable key outside this build's pins. The old receipt
                # is well formed and newer, so retaining it would block the offer.
                issued = self.payload['issued'] + 1
                self.sign(key=2, issued=issued)
                header, body = self.s.feed.decode().split('\n', 1)
                seen.write_text(json.dumps(dict(issued=issued, signature=header.split()[1],
                                                text=body, checked=issued, preference=0, refused=0)))
                self.sign()
            self.start()
            self.marker('ready')
            assert self.s.staged_at_request == [False]
            assert self.s.log == [self.s.feed_path, self.s.archive_path]
            assert json.loads(seen.read_text())['issued'] == self.payload['issued']
            self.quit()
            self.verify(damage + ' clears staging and recovers', 2)

        self.reset()
        self.start(kill='ready')
        self.ended()
        receipt = seen.read_bytes()
        seen.chmod(0)
        try:
            self.start()
            self.marker('checked')
            self.quit()
            assert not self.s.log and ready.exists()
        finally:
            seen.chmod(0o600)
        assert seen.read_bytes() == receipt
        self.verify('unreadable receipt blocks requests and install')

        self.reset()
        try:
            for name in ('trash', 'ready-1', 'ready-2'):
                old = self.state / name
                shutil.copytree(self.old, old)
                locked = old / 'Contents/Resources/LICENSE'
                os.chflags(locked, stat.UF_IMMUTABLE)
                assert locked.stat().st_flags & stat.UF_IMMUTABLE
            self.start()
            self.marker('ready')
            self.quit()
            assert self.s.log == [self.s.feed_path, self.s.archive_path]
            self.verify('locked files in replaced apps and trash do not block installation', 2)
        finally:
            for path in self.state.rglob('LICENSE'):
                if path.stat().st_flags & stat.UF_IMMUTABLE:
                    os.chflags(path, 0)

        self.reset()
        extra = self.app / 'Contents/Resources/unsealed'
        extra.write_text('changed')
        self.start()
        self.marker('damaged')
        self.quit()
        assert not self.s.log and not ready.exists()
        extra.unlink()
        self.verify('damaged installed app reports manual repair before any request')

        self.reset()
        library = Path('Contents/Frameworks/libzonu-update-1.dylib')
        (self.app / library).unlink()
        self.start()
        self.marker('damaged')
        self.quit()
        assert not self.s.log and not ready.exists()
        shutil.copy2(self.old / library, self.app / library)
        self.verify('missing update library points to the website')

        self.reset()
        self.start(kill='ready')
        self.ended()
        self.s.feed = flip(self.s.feed)
        self.start()
        self.marker('checked')
        # Wait for the UI to consume both startup and failed refresh replies.
        shown = self.root / 'shown'
        until(lambda: shown.exists() and shown.stat().st_size >= 2, 'ready again after failure')
        assert self.s.log == [self.s.feed_path]
        self.restart()
        self.verify('failed refresh keeps Restart to update available', 2)

    def regressions(self):
        self.reset()
        self.start()
        self.marker('ready')
        with (self.app / 'Contents/MacOS/zonu').open('rb') as executable:
            fcntl.flock(executable, fcntl.LOCK_SH | fcntl.LOCK_NB)
            self.quit()
            self.verify('another process holds the executable')
        self.reset()
        box = Path(tempfile.mkdtemp(dir=self.root))
        shutil.copytree(self.new, box / 'app')
        plist = box / 'app/Contents/Info.plist'
        sp.run(['plutil', '-replace', 'LSMinimumSystemVersion', '-string', '99.0', plist], check=True)
        sp.run(['codesign', '-f', '-s', '-', box / 'app'], check=True)
        self.s.archive, metadata = self.archive(box)
        self.sign(**metadata)
        self.start()
        self.marker('ready')
        self.restart()
        assert json.loads((self.state / 'seen.json').read_text())['refused'] == 2
        self.verify('macOS explicitly refused launch, original restored and reopened')
        for setting in ('{"automatic":false,"changed":1}', '{'):
            self.reset()
            self.start(kill='ready')
            self.ended()
            (self.state / 'settings.json').write_text(setting)
            self.start()
            time.sleep(1.65)
            self.quit()
            assert not self.s.log and not (self.state / 'ready-2').exists()
            self.verify('off or unreadable preference suppresses traffic and install')
        self.reset()
        self.start()
        self.marker('ready')
        self.restart(slow=True)
        self.verify('14 s launch, timeout left the running upgrade intact', 2)
        self.reset()
        self.start()
        self.marker('ready')
        self.signal('edit')
        (self.root / 'stable').chmod(0o500)
        try:
            self.quit()
            self.verify('failed final save')
        finally:
            (self.root / 'stable').chmod(0o755)
        # Normalize the fixture via the same final save, then force another save during a stalled callback.
        self.reset()
        self.start()
        self.quit()
        self.books['stable'] = files(self.root / 'stable')
        self.reset()
        self.signal('stall')
        self.start()
        self.marker('stalled')
        self.quit()
        self.marker('resumed')
        assert (self.root / 'saved').stat().st_mtime_ns < (self.root / 'resumed').stat().st_mtime_ns
        self.verify('stalled callback resumed after final save')
        (self.root / 'edit').unlink()

    def offline(self):
        self.reset()
        self.s.shutdown()
        self.s.server_close()
        self.start()
        self.marker('checked')
        self.quit()
        assert (self.root / 'feed').exists() and not (self.root / 'record').exists()
        self.verify('offline')


def main():
    if not __debug__:
        raise RuntimeError('Python assertions must be on')
    os.umask(0o077)
    root = Path(tempfile.mkdtemp(prefix='zonu-proof-', dir='/private/tmp'))
    print('Scratch directory', root, flush=True)
    sp.run(['swiftc', HERE / 'signer.swift', '-o', root / 'signer'], check=True)
    benchmark = '--benchmark' in sys.argv
    with http.server.ThreadingHTTPServer(('127.0.0.1', 0), Server) as server, \
            sp.Popen([root / 'signer'], stdin=sp.PIPE, stdout=sp.PIPE, text=True) as signer:
        server.private = True
        ident = prepare(root, signer.stdout, server.server_port, benchmark)
        if benchmark:
            return
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            for channel in CHANNELS:
                Run(root, ident, channel, server, signer).success()
            run = Run(root, ident, 'stable', server, signer)
            run.manual()
            run.attacks()
            run.recovery()
            run.regressions()
            run.interrupts()
            run.places()
            run.offline()
        finally:
            cleanup(root)
    shutil.rmtree(root)


if __name__ == '__main__':
    main()
