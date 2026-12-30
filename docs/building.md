# Building Ding

You need a Mac with Apple silicon and macOS 15 or later.

## 1. Apple's Command Line Tools

    xcode-select --install

They bring the compiler for the Objective-C parts, and `iconutil`, `codesign` and `hdiutil` come with macOS. The full Xcode isn't needed.

## 2. Blood 0.0.26

Ding is pinned to Blood 0.0.26, so ask the installer for that version:

    curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.26
    export PATH="$HOME/.blood/bin:$PATH"
    blood --version          # blood 0.0.26 (…)

It is a download of about 140 MB and goes to `~/.blood`. The installer checks its SHA-256.

**You already have another version of Blood?** The first command would make 0.0.26 your default. Put it beside yours instead:

    curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.26 --no-default

`toolchain: "0.0.26"` in `package.blood` makes your `blood` switch to it inside this folder, and only there.

## 3. Get the code

    git clone https://github.com/weleo/ding.git
    cd ding

## 4. Run it

    export DING_HOME="$(mktemp -d)"      # a scratch folder, so that your own to-dos stay out of it
    blood run --release

Without `DING_HOME`, Ding opens the to-dos in `~/Library/Application Support/Ding`. Only one Ding can use a folder at a time.

## 5. Check it

    blood check && blood lint
    blood test

[testing.md](testing.md) says more. The first `blood check` also downloads the packages that `package.lock` names.

## 6. Make the app

    ./mac/bundle.sh

This writes `build/Ding.app` and `build/Ding.dmg`. The app is signed for this Mac only (*ad hoc*), not with an Apple Developer ID. The one you
built opens right away; a copy that was downloaded is stopped by macOS until it is allowed in System Settings → Privacy & Security.
How versions are published is in [releasing.md](releasing.md).

## What is pinned

Everything that comes from outside is fixed: the compiler in `package.blood`, and each package in `package.lock` with its Git commit and
BLAKE3 hash. That makes the app reproducible: two builds of one commit, in different folders, came out the same to the byte. Compare yours with

    shasum -a 256 build/Ding.app/Contents/MacOS/ding

That was tried on one Mac only. Another version of the Command Line Tools may give another result. `Ding.dmg` differs each time, because it holds the
time it was made.
