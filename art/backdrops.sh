#!/bin/bash
# Only the decorative page backgrounds. Run separately from pictures.sh, which also updates the app preview.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d); trap 'rm -r "$work"' EXIT
blood run --release zonu.artwork.main -- "$work" backdrop
python3 - "$work/night-lake.png" <<'PY'
import sys
from PIL import Image, ImageChops, ImageFilter
lake = Image.open(sys.argv[1]).convert("RGB")
# Moon at 91% across the wide cut. Stop short of it on phones, keeping more water.
wide = lake.crop((0, 180, 2592, 1800))
tall = lake.crop((320, 0, 1920, 2000))
for name, frame, size in [("1280", wide, (1280, 800)), ("2080", wide, (2080, 1300)), ("tall", tall, (1120, 1400))]:
    picture = frame.resize(size, Image.LANCZOS)
    # Cap star highlights behind the type relative to the nearby sky. Leave the lake sharp.
    sky = picture.crop((0, 0, size[0], size[1] // 2))
    limit = sky.filter(ImageFilter.BoxBlur(3)).point(lambda v: min(255, v + 28))
    picture.paste(ImageChops.darker(sky, limit), (0, 0))
    picture.save(f"site/img/night-lake-{name}.webp", quality=80, method=6)
PY
