# Building Zonu

You need a Mac with Apple silicon and macOS 15 or later.

## 1. Apple's Command Line Tools

    xcode-select --install

They bring the compiler for the Objective-C parts, and `iconutil`, `codesign` and `hdiutil` come with macOS. The full Xcode isn't needed.

## 2. Blood 0.0.26

Zonu is pinned to Blood 0.0.26, so ask the installer for that version.

**If you already have another version of Blood**, put 0.0.26 beside it. Your default stays as it is, and `toolchain: "0.0.26"` in
`package.blood` makes your `blood` switch inside this folder, and only there:

    curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.26 --no-default

**If you don't have Blood yet**, this installs it. It would also make 0.0.26 the default in place of any other version in `~/.blood`:

    curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.26
    export PATH="$HOME/.blood/bin:$PATH"

Either way it is a download of about 140 MB, whose SHA-256 the installer checks, and goes to `~/.blood`. `blood --version` in Zonu's folder
then says 0.0.26.

## 3. Get the code

    git clone https://github.com/weleo/zonu.git
    cd zonu

## 4. Run it

    export ZONU_HOME="$(mktemp -d)"      # a scratch folder, so that your own to-dos stay out of it
    blood run --release

Without `ZONU_HOME`, Zonu opens the to-dos in `~/Library/Application Support/Zonu`. Only one Zonu can use a folder at a time.
Zonu Nightly has a folder of its own beside it, and `ZONU_NIGHTLY_HOME` for another one. `ZONU_HOME` never leads it anywhere.

## 5. Check it

    blood check && blood lint
    blood test

[testing.md](testing.md) says more. The first `blood check` also downloads the packages that `package.lock` names.

## 6. Make the app

    ./mac/bundle.sh

This writes `build/Zonu.app` and `build/Zonu.dmg`, and with `nightly` behind it those of Zonu Nightly. It works in a copy of the source, so nothing
else here changes. The app is signed for this Mac only (*ad hoc*), not with an Apple Developer ID. The one you
built opens right away; a copy that was downloaded is stopped by macOS until it is allowed in System Settings → Privacy & Security.
How versions are published is in [releasing.md](releasing.md).

## What is pinned

Everything that comes from outside is fixed: the compiler in `package.blood`, and each package in `package.lock` with its Git commit and
BLAKE3 hash. That makes the app reproducible: two builds of one commit, in different folders, came out the same to the byte. Compare yours with

    shasum -a 256 build/Zonu.app/Contents/MacOS/zonu

That was tried on one Mac only. Another version of the Command Line Tools may give another result. `Zonu.dmg` differs each time, because it holds the
time it was made.
