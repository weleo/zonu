#!/usr/bin/env python3
"""Run from the root of a clean Zonu checkout. See README.md."""
from collections import Counter
from contextlib import contextmanager
from pathlib import Path
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

CORE = 'core/app.blood'
TABLE = Path(__file__).resolve().with_name('fields')
TAG = 'zonuprobe_'
PANE = '    pub pane: Pane = Pane {}\n'
START = time.monotonic()


def require(ok, message):
    if not ok:
        sys.exit('STOP: ' + message)


def table():
    dest = {}
    for n, line in enumerate(TABLE.read_text().splitlines(), 1):
        row = line.split()
        require(len(row) == 2 and row[0] in ('App', 'Pane'), f'{TABLE}:{n}: {line}')
        owner, name = row
        require(name not in dest, f'{TABLE}:{n}: duplicate field {name}')
        dest[name] = owner
    return dest


def declarations(src, owner):
    # Zonu uses one field per line. Take its leading blank lines, docs and attributes too.
    matches = list(re.finditer(r'^pub struct ' + owner + r' \{\n(.*?)^\}', src, re.M | re.S))
    require(len(matches) == 1, f'{CORE}: expected one pub struct {owner}')
    block, = matches
    fields = {}
    pending = ''
    for n, line in enumerate(block[1].splitlines(True), src.count('\n', 0, block.start(1)) + 1):
        pending += line
        if not line.strip() or line.lstrip().startswith(('//', '@')):
            continue
        field = re.match(r'    (?:(?:pub|priv) )?(\w+):', line)
        require(field and field[1] not in fields, f'{CORE}:{n}: cannot split {owner}: {line}')
        fields[field[1]] = pending
        pending = ''
    require(not pending, f'{CORE}: unattached text at end of {owner}: {pending}')
    return block, fields


def inventory(src, dest):
    _, fields = declarations(src, 'App')
    done = 'pane' in fields
    if done:
        require(fields.pop('pane') == PANE, f'{CORE}: unexpected pane declaration')
        _, pane = declarations(src, 'Pane')
        require(not fields.keys() & pane.keys(), f'{CORE}: field in both structs')
        fields.update(pane)
    extra = sorted(fields.keys() - dest.keys())
    gone = sorted(dest.keys() - fields.keys())
    require(not extra and not gone, f'{CORE}: {len(fields)} fields. Missing from table: {extra}. Gone from code: {gone}')
    if done:
        require(set(pane) == {k for k in dest if dest[k] == 'Pane'}, f'{CORE}: wrong Pane fields')
    return done


def edit(src, changes):
    parts, pos = [], 0
    for lo, hi, insertion in sorted(changes):
        require(pos <= lo <= hi, f'overlapping changes near {src[lo:lo+60]}')
        parts.extend((src[pos:lo], insertion))
        pos = hi
    return ''.join(parts) + src[pos:]


# Keep offsets into the original. Ignore comments, raw strings and the constant
# parts of strings, but scan code inside ${...}, including nested strings.
TOKEN = re.compile(r"'(?:\\.|[^'\\])*'|" r'//[^\n]*|r(#+)"[\s\S]*?"\1|\w+|\.\.|->|\S')
STRING = re.compile(r'\\.|\$\$|\$\{|"|[^"\\$]+|\$')


def tokens(src, path):
    pos, stack = 0, []
    while pos < len(src):
        string = stack and stack[-1] == '"'
        t = STRING.match(src, pos) if string else TOKEN.search(src, pos)
        if not t:
            break
        pos = t.end()
        if string:
            if t[0] == '${':
                stack.append('}')
            elif t[0] == '"':
                stack.pop()
            else:
                continue
        elif t[0].startswith('//'):
            continue
        elif t[0] in ('"', '{'):
            stack.append('"' if t[0] == '"' else '}')
        elif t[0] == '}':
            if not stack or stack.pop() != '}':
                sys.exit('STOP: ' + where(path, src, pos) + ': unmatched }')
        yield t
    require(not stack, f'{path}: unclosed string or brace')


def where(path, src, pos):
    return f'{path}:{src.count(chr(10), 0, pos)+1}'


def literals(path, src, owner):
    """Yield lists of (name, start, end) for explicit struct initializers."""
    if not re.search(r'\b' + owner + r'\s*\{', src):
        return
    ts = list(tokens(src, path))
    for i, t in enumerate(ts[:-1]):
        if t[0] != owner or ts[i+1][0] != '{' or (i and ts[i-1][0] in ('struct', '->')):
            continue
        if i >= 3 and [v[0] for v in ts[i-3:i]] == ["->", "zonu", "."]:
            continue
        if owner == 'Pane' and not (i >= 4 and [v[0] for v in ts[i-4:i]] == ['pane', ':', 'zonu', '.']):
            continue
        start = i + 2
        fields, depth = [], 0
        for j in range(start, len(ts)):
            word = ts[j][0]
            if depth == 0 and (word in (',', '}') or
                               (j > start and '\n' in src[ts[j-1].end():ts[j].start()] and
                                ts[j+1][0] == ':')):
                if start < j:
                    name, lo, hi = ts[start][0], ts[start].start(), ts[j-1].end()
                    require(name == '..' or j == start + 1 or ts[start+1][0] == ':',
                            where(path, src, lo) + ': ambiguous initializer ' + src[lo:hi])
                    fields.append((name, lo, hi))
                if word == '}':
                    break
                start = j + (word == ',')
            if word in ('(', '[', '{', '${'):
                depth += 1
            if word in (')', ']', '}'):
                depth -= 1
        yield fields


def probe(path, src, split):
    """Temporary names for every declaration and explicit initializer key."""
    changes = []
    for owner in (('App', 'Pane') if split else ('App',)):
        if path == CORE:
            block, fields = declarations(src, owner)
            pos = block.start(1)
            for name, raw in fields.items():
                if name != 'pane':
                    at = pos + raw.rfind('\n', 0, len(raw)-1) + 1
                    at = src.index(name + ':', at)
                    changes.append((at, at, TAG))
                pos += len(raw)
        for fields in literals(path, src, owner):
            for name, lo, hi in fields:
                if name not in ('..', 'pane'):
                    label = TAG + name + ': ' if src[lo:hi] == name else TAG
                    changes.append((lo, lo, label))
    return edit(src, changes)


def write(files):
    for path, src in files.items():
        Path(path).write_text(src)


def wait_for_speed():
    # Match the script itself, not shells whose command text mentions it.
    # Exclude -c shell wrappers, but allow multiple flags and spaces in the path.
    pattern = r'^([^ ]*/)?(ba|z)?sh (-[^ c]+ )*([^-].*/)?tools/speed[.]sh( |$)'
    while True:
        status = subprocess.run(['pgrep', '-f', pattern], stdout=subprocess.DEVNULL).returncode
        if status == 1:
            return
        require(status == 0, 'could not check for the speed measurement')
        print('Waiting for tools/speed.sh to exit', flush=True)
        time.sleep(60)


def check_probe(files):
    write(files)
    wait_for_speed()
    start = time.monotonic()
    p = subprocess.run(['blood', 'check', '--all-errors', '--json'], stdout=subprocess.PIPE, text=True)
    result = json.loads(p.stdout)
    errors = result['diagnostics']
    print(f'  probe check: {len(errors)} diagnostics, {time.monotonic()-start:.1f}s', flush=True)
    require(errors or (result['ok'] and not p.returncode), p.stdout[:600])
    return errors


def site(ts, start, name):
    """Follow the diagnostic's receiver chain, skipping call arguments and indexes."""
    depth = 0
    for i in range(start, len(ts)):
        word = ts[i][0]
        if word in ('(', '[', '{', '${'):
            depth += 1
        elif word in (')', ']', '}'):
            depth -= 1
            if depth < 0:
                return None
        elif depth == 0 and i > start:
            if ts[i-1][0] == '.':
                if word == name and (i+1 == len(ts) or ts[i+1][0] != '('):
                    return i
            elif word != '.':
                return None
    return None


def bind(files, dest):
    # Blood points at the start of the receiver. Batch other occurrences in
    # the same function as candidates. ONLY a successful check with all old
    # names gone and all new names unique certifies the bindings.
    trial = {p: probe(p, s, False) for p, s in files.items()}
    rejected = set()
    while True:
        errors = check_probe(trial)
        if not errors:
            return trial
        by_file = {}
        for err in errors:
            m = re.search(r'unknown_field: no `(\w+)` field on ([^: ]+).*?\n +--> (.*?):(\d+):(\d+)', err)
            if m and (m[2] == 'zonu.App' or m[1].startswith(TAG)):
                by_file.setdefault(m[3], []).append((int(m[4]), int(m[5]), m[1]))
        changed = 0
        for path, misses in by_file.items():
            src = trial[path]
            ts = list(tokens(src, path))
            lines = [0] + [m.end() for m in re.finditer('\n', src)]
            index = {t.start(): i for i, t in enumerate(ts)}
            scopes, scope = [], 0
            for i, t in enumerate(ts):
                if t[0] in ('fn', 'test'):
                    scope = i
                scopes.append(scope)
            exact, hints, rejected_at, edits = set(), set(), set(), []
            for row, col, name in misses:
                pos = lines[row-1] + col-1
                i = site(ts, index[pos], name) if pos in index else None
                if i is None:
                    continue
                if name.startswith(TAG):
                    rejected_at.add(i)
                else:
                    exact.add(i)
                    hints.add((scopes[i], src[pos:ts[i-1].start()]))
            for i, t in enumerate(ts):
                name = t[0]
                if i < 2 or ts[i-1][0] != '.' or name.removeprefix(TAG) not in dest:
                    continue
                if i+1 < len(ts) and ts[i+1][0] == '(':
                    continue
                j = i-2
                while j >= 2 and (ts[j-1][0] == '.' or (ts[j][0] == ')' and ts[j-1][0] == '(')):
                    j -= 2
                receiver = src[ts[j].start():ts[i-1].start()]
                key = (path, i)
                if i in rejected_at:
                    rejected.add(key)
                    edits.append((t.start(), t.start()+len(TAG), ''))
                elif not name.startswith(TAG) and key not in rejected and (i in exact or (scopes[i], receiver) in hints):
                    edits.append((t.start(), t.start(), TAG))
            changed += len(edits)
            trial[path] = edit(src, edits)
        require(changed, '\n'.join(errors[:6]))


def certified(path, src, trial):
    # Transfer just the certified dot accesses. Literal shorthands expanded
    # for the compiler stay shorthand in the real source.
    dots = r'\.\w+'
    edits = [(a.start(), a.end(), b[0]) for a, b in
             zip(re.finditer(dots, src), re.finditer(dots, trial)) if a[0] != b[0]]
    marked = edit(src, edits)
    require(marked.replace(TAG, '') == src and probe(path, marked, False) == trial,
            path + ': cannot trace temporary names to original source')
    return marked


def check_grouping(src, fields, indices, here):
    # Pulling later values up to the first Pane key crosses some App
    # initializers. Only allow simple reads and transfers of distinct fields.
    projection = r'\w+\.(?:pane\.)?' + TAG + r'\w+'
    simple = (r'true|false|\d+|\w+(?:\.\w+)*(?: [=!]= "\w+")?|'
              + projection + r'\.clone\(\)|std\.mem\.take\(mut ' + projection +
              r'\)|std\.mem\.replace\(mut ' + projection + r', zonu\.\w+ \{\}\)')
    crossed = set()
    for i in range(indices[0]+1, indices[-1]+1):
        if i in indices and not crossed:
            continue
        _, lo, hi = fields[i]
        value = src[lo:hi].split(':', 1)[-1].strip()
        reason = here + ': check initializer order at ' + src[lo:hi].replace(TAG, '')
        require(re.fullmatch(simple, value), reason)
        names = set(re.findall(TAG + r'\w+', value))
        if i in indices:
            require(not names & crossed, reason)
        else:
            crossed.update(names or {value})


def move(path, src, dest):
    if path == CORE:
        block, fields = declarations(src, 'App')
        body = {k: ''.join(v for n, v in fields.items() if dest[n] == k) for k in ('App', 'Pane')}
        src = edit(src, [(block.start(), block.end(), 'pub struct Pane {\n' + body['Pane'] +
                          '}\n\npub struct App {\n' + body['App'] + PANE + '}')])
    src = re.sub(TAG + r'(\w+)', lambda m: ('pane.' if dest[m[1]] == 'Pane' else '') + m[0], src)
    edits = []
    for fields in literals(path, src, 'App'):
        indices = [i for i, (name, _, _) in enumerate(fields) if dest.get(name) == 'Pane']
        if not indices:
            continue
        inside = [src[lo:hi] for i, (_, lo, hi) in enumerate(fields) if i in indices]
        _, first, end = fields[indices[0]]
        here = where(path, src, first)
        if indices[-1] - indices[0] + 1 != len(indices):
            check_grouping(src, fields, indices, here)
            print(f'  {here}: grouped interleaved fields: {inside}'.replace(TAG, ''))
        if fields[-1][0] == '..':
            _, lo, hi = fields[-1]
            spread = src[lo:hi]
            require(re.fullmatch(r'\.\.\s*\w+', spread), here + ': need a simple local spread: ' + spread)
            inside.append(spread + '.pane')
        edits.append((first, end, 'pane: zonu.Pane { ' + ', '.join(inside) + ' }'))
        for i in indices[1:]:
            _, lo, hi = fields[i]
            prev = fields[i-1][2]
            require(re.fullmatch(r'[\s,]+', src[prev:lo]), here + ': comment between grouped fields')
            edits.append((prev, hi, ''))
    return edit(src, edits)


def verify(path, old, new, dest):
    """Read the result afresh. No edit log. Interleave by original key order,
    taking every field, initializer and binding from the transformed text."""
    if path == CORE:
        _, before = declarations(old, 'App')
        a, kept = declarations(new, 'App')
        p, moved = declarations(new, 'Pane')
        require(kept.pop('pane', '') == PANE and new[p.end():a.start()] == '\n\n', path + ': split')
        for owner, found in [('App', kept), ('Pane', moved)]:
            require(list(found) == [k for k in before if dest[k] == owner], path + ': ' + owner + ' order')
        actual = {**kept, **moved}
        new = new[:p.start()] + 'pub struct App {\n' + ''.join(actual[k] for k in before) + '}' + new[a.end():]

    old_apps = list(literals(path, old, 'App'))
    new_apps = list(literals(path, new, 'App'))
    require(len(old_apps) == len(new_apps), path + ': App literal count changed')
    changes = []
    for orig, now in zip(old_apps, new_apps):
        keys = [k for k, _, _ in orig]
        window = [k for k in keys if dest.get(k) == 'Pane']
        if not window:
            continue
        here = where(path, old, orig[0][1])
        outer = [k for k in keys if k not in window]
        outer.insert(keys.index(window[0]), 'pane')
        require(outer == [k for k, _, _ in now], here + ': outer literal order')
        values = {k: new[lo:hi] for k, lo, hi in now}
        pane = values.pop('pane')
        nested = list(literals(path, pane, 'Pane'))
        require(len(nested) == 1, here + ': missing nested Pane')
        inner = {k: pane[lo:hi] for k, lo, hi in nested[0]}
        require(pane == 'pane: zonu.Pane { ' + ', '.join(inner.values()) + ' }', here + ': Pane wrapper')
        if '..' in values:
            require(inner.pop('..', None) == values['..'] + '.pane', here + ': wrong spread')
        require(list(inner) == window, here + ': Pane literal order')
        values.update(inner)
        # Separators retained outside the wrapper must be unchanged (including comments).
        for i, (key, lo, _) in enumerate(now):
            if i:
                j = keys.index(window[0] if key == 'pane' else key)
                require(new[now[i-1][2]:lo] == old[orig[j-1][2]:orig[j][1]], here + ': outer separator')
        # Reinsert only the original separators, never the old field values.
        flat = ''
        for i, (name, lo, _) in enumerate(orig):
            if i:
                flat += old[orig[i-1][2]:lo]
            flat += values[name]
        changes.append((now[0][1], now[-1][2], flat))
    flat = edit(new, changes)
    for m in re.finditer(r'(\.pane)?\.' + TAG + r'(\w+)', flat):
        if bool(m[1]) != (dest[m[2]] == 'Pane'):
            sys.exit('STOP: ' + where(path, flat, m.start()) + ': ' + m[0])
    flat = flat.replace('.pane.' + TAG, '.' + TAG)
    if old != flat:
        n = next((i for i, (a, b) in enumerate(zip(old, flat)) if a != b), min(len(old), len(flat)))
        sys.exit('STOP: ' + where(path, old, n) + f': flattened text differs: {old[n:n+50]!r} / {flat[n:n+50]!r}')


def counts(files, dest, split):
    decl = Counter()
    for owner in (('App', 'Pane') if split else ('App',)):
        _, fields = declarations(files[CORE], owner)
        decl.update(fields.keys())
    uses = Counter(re.findall(TAG + r'(\w+)', '\n'.join(files.values())))
    require(set(decl) - {'pane'} == {TAG + k for k in dest}, 'unexpected declarations')
    return {k: (decl[TAG+k], uses[k] - decl[TAG+k]) for k in dest}


def blood(*args):
    wait_for_speed()
    start = time.monotonic()
    print('blood', *args, flush=True)
    result = subprocess.run(['blood', *args], stdout=subprocess.PIPE, text=True)
    print(result.stdout.strip(), f'({time.monotonic()-start:.1f}s)', flush=True)
    require(not result.returncode, 'blood ' + args[0])
    return result.stdout


def shots(out):
    out.mkdir()
    blood('run', '--release', 'zonu.shot.main', '--', str(out))
    items = {p.relative_to(out): p for p in out.rglob('*') if p.is_file()}
    require(any(p.suffix == '.png' for p in items), f'no PNGs under {out}')
    return items


def git(*args):
    return subprocess.check_output(['git', *args], text=True).strip()


def clean(head, branch):
    require(git('rev-parse', 'HEAD') == head and git('branch', '--show-current') == branch
            and not git('status', '--porcelain'), 'need a clean, unchanged checkout')


@contextmanager
def scratch_copy(root):
    scratch = Path.home() / 'zonu-shots/27-windows'
    scratch.mkdir(parents=True, exist_ok=True)
    tmp = Path(tempfile.mkdtemp(dir=scratch, prefix='move-'))
    print('Scratch', tmp, flush=True)
    try:
        for var in ('ZONU_HOME', 'ZONU_NIGHTLY_HOME'):
            (tmp / var).mkdir()
            os.environ[var] = str(tmp / var)
        work = tmp / 'src'
        for name in git('ls-files', '-z').split('\0')[:-1]:
            target = work / name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(name, target)
        os.chdir(work)
        yield tmp
    except BaseException:
        print('Kept scratch folder:', tmp, file=sys.stderr)
        raise
    finally:
        os.chdir(root)
    shutil.rmtree(tmp)


def compare_shots(tmp, files, changed):
    write({p: files[p] for p in changed})
    before = shots(tmp / 'before')
    write(changed)
    pictures = shots(tmp / 'after')
    require(before.keys() == pictures.keys(), f'picture list changed: {before.keys() ^ pictures.keys()}')
    different = [str(p) for p in before if before[p].read_bytes() != pictures[p].read_bytes()]
    require(not different, f'changed pictures: {different}')
    print(len(before), 'pictures byte-identical')


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument('--trial', action='store_true', help='stop after lint without writing to the checkout')
    parser.add_argument('--allow-protected', action='store_true', help='allow main or a detached HEAD')
    args = parser.parse_args()
    dest = table()
    require(Path(CORE).exists(), 'run at the Zonu root')
    root = Path.cwd()
    branch = git('branch', '--show-current')
    require(args.allow_protected or branch not in ('', 'main'), 'use a feature branch (main or detached HEAD)')
    head = git('rev-parse', 'HEAD')
    print('Base', head, flush=True)
    done = inventory(Path(CORE).read_text(), dest)
    if not done:
        clean(head, branch)
    moved = [k for k in dest if dest[k] == 'Pane']
    print(f'Inventory matches: {len(dest)} fields, {len(dest)-len(moved)} App, {len(moved)} Pane')
    with scratch_copy(root) as tmp:
        if done:
            blood('check')
            print('Already split. 0 changes.')
            return
        files = {str(p): p.read_text() for p in Path('.').rglob('*.blood')}
        for path, src in files.items():
            require(TAG not in src, path + ': probe prefix already in use')
        start = time.monotonic()
        trial = bind(files, dest)
        print(f'Bound original uses in {time.monotonic()-start:.1f}s')
        start = time.monotonic()
        original = {p: certified(p, s, trial[p]) for p, s in files.items()}
        result = {p: move(p, s, dest) for p, s in original.items()}
        transformed = {p: probe(p, s, True) for p, s in result.items()}
        print(f'Prepared split in {time.monotonic()-start:.1f}s')
        errors = check_probe(transformed)
        require(not errors, '\n'.join(errors[:6]))
        start = time.monotonic()
        prior, after = counts(trial, dest, False), counts(transformed, dest, True)
        for name in dest:
            require(prior[name] == after[name], f'{name}: {prior[name]} -> {after[name]}')
        for p in files:
            verify(p, original[p], result[p], dest)
        output = {p: s.replace(TAG, '') for p, s in result.items()}
        require(inventory(output[CORE], dest), 'missing Pane')
        changed = {p: s for p, s in output.items() if files[p] != s}
        print(f'Counted, flattened and matched {len(files)} files including bindings in {time.monotonic()-start:.1f}s')
        write(output)
        blood('check')
        require(json.loads(blood('lint', '--json'))['count'] == 0, 'lint findings')
        if args.trial:
            print('Trial only. Skipped pictures, tests and checkout writes.')
        else:
            compare_shots(tmp, files, changed)
            blood('test')
            os.chdir(root)
            clean(head, branch)
            write(changed)
    print('field destination declarations-before after uses-before after')
    for k in dest:
        print(k, dest[k], prior[k][0], after[k][0], prior[k][1], after[k][1])
    print(f'{len(changed)} files changed, {len(moved)}/{len(dest)} fields moved, '
          f'{sum(after[k][1] for k in moved)} uses rewritten, '
          f'{sum(n for _, n in after.values())} explicit uses, {time.monotonic()-START:.1f}s')


if __name__ == '__main__':
    main()
