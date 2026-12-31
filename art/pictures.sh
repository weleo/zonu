#!/bin/bash
# Draws every picture that has Zonu's window or icon in it: ./art/pictures.sh
#   docs/zonu.png, docs/zonu-dark.png        for the README
#   site/img/detail*.webp, week*.webp        for the opening page, 2360 px wide and smaller. Those with -de are for the German one
#   site/img/scene-*.webp, thumb-*.jpg      for the demo and its picker
#   site/img/icon*, site/favicon.ico         the icons. When they change, raise their ?v= in the pages
#   site/img/preview.jpg, preview-de.jpg     what a link to the website shows, in both languages
# Needs Google Chrome, and Python with Pillow, because macOS reads WebP but doesn't write it: pip install pillow.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d); trap 'rm -r "$work"' EXIT
mkdir "$work/shots" "$work/shots-de" "$work/art"
blood run --release zonu.shot.main -- "$work/shots" site
blood run --release zonu.shot.main -- "$work/shots-de" site de
blood run --release zonu.artwork.main -- "$work/art"

shoot() { # PAGE#WHAT, width, height, pixels per point, file
  "${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}" --user-data-dir="$work/profile" --headless --hide-scrollbars --force-device-scale-factor="$4" \
    --default-background-color=00000000 --window-size="$2,$3" --allow-file-access-from-files --screenshot="$5" "file://$PWD/art/$1" 2> /dev/null
}
for shot in detail detail-dark week-dark; do shoot "window.html#$work/shots/site-$shot.png" 1180 760 2 "$work/$shot.png"; done
for shot in detail week-dark; do shoot "window.html#$work/shots-de/site-$shot.png" 1180 760 2 "$work/$shot-de.png"; done
shoot "preview.html#$work/art/icon-512.png,$work/shots/site-detail.png" 1200 630 1 "$work/preview.png"
shoot "preview.html#$work/art/icon-512.png,$work/shots-de/site-detail.png,de" 1200 630 1 "$work/preview-de.png"

cp "$work"/art/icon* site/img/
cp "$work/art/favicon.ico" site/
python3 - "$work" <<'PY'
import sys
from pathlib import Path
from shutil import copyfile
from PIL import Image
work = sys.argv[1]
# Night lake uses the responsive page background. Every other button loads its own scene on demand.
out = Path("site/img")
for path in Path(work, "art").glob("scene-*.png"):
    scene = Image.open(path).convert("RGB")
    if path.stem != "scene-3":
        scene.save(out / f"{path.stem}.webp", quality=84, method=6)
    thumb = path.stem.replace("scene-", "thumb-")
    scene.resize((160, 100), Image.LANCZOS).save(out / f"{thumb}.jpg", quality=87, optimize=True)
# The old domain forwards these four names directly. Show Night lake and Dunes at those addresses.
for old, new in [(0, 3), (5, 4)]:
    source = "night-lake-2080.webp" if new == 3 else f"scene-{new}.webp"
    copyfile(out / source, out / f"scene-{old}.webp")
    copyfile(out / f"thumb-{new}.jpg", out / f"thumb-{old}.jpg")

def window(name): return Image.open(f"{work}/{name}.png").convert("RGBA")
def sized(picture, width): return picture.resize((width, round(width * picture.height / picture.width)), Image.LANCZOS)
for name, to in [("detail", "zonu"), ("detail-dark", "zonu-dark")]:
    sized(window(name), 1600).save(f"docs/{to}.png", optimize=True)
for name, to in [("detail", "detail"), ("week-dark", "week"), ("detail-de", "detail-de"), ("week-dark-de", "week-de")]:
    window(name).save(f"site/img/{to}.webp", quality=88, method=6)
    for width in (800, 1200, 1600):
        sized(window(name), width).save(f"site/img/{to}-{width}.webp", quality=82, method=6)
for name in ("preview", "preview-de"):
    Image.open(f"{work}/{name}.png").convert("RGB").save(f"site/img/{name}.jpg", quality=88, optimize=True, progressive=True)
PY
ls -l docs/zonu*.png site/img/{detail,week,icon,preview}* site/favicon.ico
