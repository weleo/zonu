"""Only mutate copies in a fresh private directory. No trial mode in the shipped source."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import json
import os
import re
import shutil
import subprocess as sp

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
BASE = 'nu.zo.proof'
CHANNELS = ('stable', 'nightly')


def version(channel, number):
    return f'0.3.{number - 1}' + ('-nightly.20261230+abc1234' if channel == 'nightly' else '')


def fixture(root):
    for channel in CHANNELS:
        path = root / channel
        path.mkdir()
        if channel == 'nightly':
            (path / '.zonu-nightly').touch()
        (path / '.zonu.json.lock').touch()
        (path / 'attachment').write_bytes(os.urandom(8192))
        todos = [dict(id=i + 2, list=1, title=f'{channel} · Bread {i}') for i in range(500)]
        todos[0]['files'] = [dict(id=502, name='attachment', path=str(path / 'attachment'))]
        book = dict(next_id=503, lists=[dict(id=1, name='Inbox')], todos=todos, prefs=dict(sound=False, notify=False))
        (path / 'zonu.json').write_text(json.dumps(book))


def change(path, pattern, replacement):
    text, n = re.subn(pattern, lambda match: replacement, path.read_text(), flags=re.M)
    if n != 1:
        raise RuntimeError(f'{path.name}: {pattern} matched {n} times. Check the test hooks.')
    path.write_text(text)


def before(path, target, line):
    change(path, re.escape(target), line + '\n' + target)


def enable(source):
    script = source / 'mac/bundle.sh'
    change(script, r'^if \[ "\$identity" != - \] && \[\[ .*', 'if true; then')
    change(script, r'  # Verify the Developer ID[\s\S]*?  # Stamp the updater', '  team=TRIALTEAM1\n  # Stamp the updater')
    change(script, r'^  codesign --verify --strict --deep -R .*', '  codesign --verify --strict --deep "$app"')


def source_copy(root, keys):
    src = root / 'source'
    shutil.copytree(REPO, src, ignore=shutil.ignore_patterns(
        '.git', '.blood', 'build', 'site', '*.dmg', '*.app', '__pycache__'))
    # A new identifier keeps Launch Services and app preferences away from the installed copy.
    ident = BASE + root.name.rsplit('-', 1)[1].replace('_', '')
    for path in [*src.glob('**/*.blood'), src / 'mac/bundle.sh', src / 'mac/update.swift']:
        text = path.read_text()
        if 'nu.zo.app' in text:
            path.write_text(text.replace('nu.zo.app', ident))
    pins = src / 'releases/updates'
    pins.mkdir(exist_ok=True)
    for channel in CHANNELS:
        (pins / (channel + '.keys')).write_text(keys.readline() + keys.readline())
    return src, ident


def bundle(root, channel, number, name):
    speed = r'^([^ ]*/)?((ba|z)?sh +)?([^ ]*/)?speed[.]sh( |$)'
    if sp.run(['pgrep', '-f', speed], stdout=sp.DEVNULL).returncode == 0:
        raise RuntimeError('Speed measurement in progress')
    env = {k: v for k, v in os.environ.items() if not k.startswith('ZONU_')}
    env.update(ZONU_OUT=str(root / name), ZONU_HOME=str(root / 'stable'), ZONU_NIGHTLY_HOME=str(root / 'nightly'),
               ZONU_BUILD=str(number), ZONU_COMMIT='abc1234', ZONU_VERSION=version(channel, number))
    print('Building', name, flush=True)
    with (root / (name + '.log')).open('w') as log:
        sp.run(['./mac/bundle.sh', channel], cwd=root / 'source', env=env, check=True, stdout=log, stderr=log)


def prepare(root, keys, port, benchmark):
    fixture(root)
    src, ident = source_copy(root, keys)
    menu = src / 'mac/menu.m'
    hooks = (HERE / 'hooks.m').read_text().replace('SCRATCH_ROOT', str(root))
    worker = src / 'update_worker.blood'
    change(worker, r'^    let .Some\(home\) = std.sys.home_dir\(\) .*',
           f'    let home = if std.sys.Env.var("PROOF_DISK").is_some() {{ "{root}/volume" }} else {{ "{root}" }}')
    swift = src / 'mac/update.swift'
    # Keep the full production URL checks, but route the final request to loopback only.
    change(swift, r'session.dataTask\(with: url\)',
           f'session.dataTask(with: URL(string: "http://127.0.0.1:{port}" + url.path)!)')
    if benchmark:
        menu.write_text(menu.read_text() + '\n' + hooks)
        bundle(root, 'stable', 1, 'without')
        enable(src)
        bundle(root, 'stable', 1, 'with')
        return ident
    enable(src)
    menu.write_text('#define MENU_DRIVER\n' + menu.read_text() + '\n' + hooks)
    before(menu, 'void zonu_menu(const uint8_t *sheet, size_t length) {', 'static void proofDrive(void);')
    before(menu, '    static ZonuMenu *target;', '    proofDrive();')
    before(src / 'mac/bundle.sh', 'codesign "${seal[@]}" "$app"',
           '''plutil -insert NSAppTransportSecurity -json '{"NSAllowsLocalNetworking":true}' "$plist"''')
    instrument(src, root)
    with ThreadPoolExecutor(2) as builds:
        jobs = [builds.submit(bundle, root, channel, number, channel + str(number))
                for channel in CHANNELS for number in (1, 2)]
        for job in jobs:
            job.result()
    return ident


def instrument(src, root):
    swift = src / 'mac/update.swift'
    change(swift, r'^    let developer = .*', '    let developer = "always"')
    change(swift, r'^    let apple = .*', '    let apple = developer')
    before(swift, '    c.createsNewApplicationInstance = true', '    c.activates = false')
    with swift.open('a') as file:
        file.write('''
private func proof(_ name: String) {
    FileManager.default.createFile(atPath: "ROOT/" + name, contents: nil)
    if unlink("ROOT/kill-" + name) == 0 { kill(getpid(), SIGKILL) }
}
'''.replace('ROOT', str(root)))
    change(swift, r'^        bytes.append\(data\)', '''
        let slow = most > 65536 && unlink("ROOT/stall") == 0
        if slow { proof("stalled"); usleep(600000) }
        bytes.append(data)
        if slow { proof("resumed") }'''.replace('ROOT', str(root)))
    before(swift, '    let copy = Data(bytes: bytes, count: n)', '    proof("checksum")')
    before(swift, '    let dir = string(into, m)', '    proof("decode")')
    before(swift, '        try ArchiveByteStream.withStream', '        proof("extract")')
    before(swift, '                remaining -= UInt64(n)',
           '                if data && remaining > n { proof("block") }')
    before(swift, '    NSWorkspace.shared.openApplication', '    proof("launch")')
    change(swift, re.escape('guard done.wait(timeout: .now() + 10) == .success else { return 2 }'),
           'guard done.wait(timeout: .now() + 10) == .success else { proof("timeout"); return 2 }')
    before(swift, '    let answer = result.load', '    proof("launched")')
    instrument_blood(src, root)


def instrument_blood(src, root):
    path = src / 'updates.blood'
    before(path, '    fn begin()', '    fn mark(name: [u8]) = "zonu_up_mark"')
    before(path, '    fn begin()', '    fn action() -> u32 = "zonu_up_action"')
    before(path, '    let .Some(lock) = std.sys.Fs.try_lock_path("$dir/updates")? else { return .Failed }',
           '    defer Up.mark("checked")')
    for name, target in {
        'place': 'let place = Up.place(',
        'feed': 'let n = Up.get(',
        'record': 'remember(dir, next)?',
        'tidy': 'tidy(dir, o.build)?',
        'download': 'if Up.get(o.url,',
        'unpack': 'if Up.unpack(',
        'signature': 'if !whole(s, app,',
        'order': 'settle(app)?',
        'sync': 'std.sys.Fs.sync(fd, .Stable)?',
        'rename': 'std.sys.Fs.rename(app, goal)?',
        'ready': '.Ready { version: o.version.clone() }\n}',
        'recheck': 'if Up.place(s.app, dir, 0)',
        'swap': 'if !swap(s, waiting)',
        'swapped': 'if identity(s.app) !=',
        'installed': 'if restart && Up.launch(',
    }.items():
        before(path, '    ' + target, f'    Up.mark("{name}")')
    main = src / 'main.blood'
    before(main, '                if zonu.updates.turn(', '''                let proof = zonu.updates.Up.action()
                if proof != 0 {
                    let ask = if proof == 1 { zonu.UpdateRequest.Toggle } else { zonu.UpdateRequest.Download }
                    r.send(mut a, .Main, .Updates { ask }, { mut a, move msg, mut c => a.update(move msg, mut c) })
                }''')
    before(main, '                if a.updates.request is .Restart {',
           '                if a.updates.status is .Available { .. } { zonu.updates.Up.mark("available") }')
    before(main, '        if writable && (a.dirty || loose) {',
           f'''        if std.sys.Fs.exists("{root}/edit") ?? false {{ a.dirty = true }}
        zonu.updates.Up.mark("save")''')
    worker = src / 'update_worker.blood'
    before(worker, '        zonu.host.set_checked(mut a.updates, reply.checked)', '''
        if a.updates.status is .Ready { .. } { Up.mark("shown") }
        if a.updates.status is .Stuck { why } && why == 6 { Up.mark("damaged") }''')
    change(worker, r'fn first_delay\(\) -> i64 needs \{ std.sys.Clock \} \{.*', 'fn first_delay() -> i64 needs { std.sys.Clock } { 1 }')
    before(main, '        if writable {\n            // Drain the outstanding copy', '        zonu.updates.Up.mark("saved")')
    before(main, '            // Home.leave has now released', '            zonu.updates.Up.mark("released")')
    # Pause the real copy after its durable staging write, before its atomic rename.
    backups = src / 'backups.blood'
    before(backups, '    zonu.nightly.rename(d, PART, path)?',
           f'''    std.sys.Fs.write_atomic("{root}/copying", "")?
    let wait = std.sync.Channel.new<u8>(1)
    defer std.sync.Channel.release(move wait)
    for _ in 0..1500u64 {{
        if !std.sys.Fs.exists("{root}/hold")? {{ break }}
        let _ = wait.recv_timeout(10_000_000)
    }}''')
    before(backups, '}\n\n/// The next time the worker should look.',
           f'    std.sys.Fs.write_atomic("{root}/copied", "")?')
    change(worker, r'^            if last <= seconds\(\) .*', '            due = seconds() + first_delay()')
