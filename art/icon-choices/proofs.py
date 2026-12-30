"""Make review sheets and measure the complete iconsets. Run with uv run art/icon-choices/proofs.py."""
# /// script
# dependencies = ["pillow==13.0.0", "fonttools==4.69.1", "brotli==1.2.1"]
# ///
from io import BytesIO
from pathlib import Path
from shutil import copyfile
from subprocess import run
from tempfile import TemporaryDirectory
import os
import zlib

from fontTools.ttLib import TTFont
from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/icon-choices/final"
NAMES = ["Night lake", "Alpenglow", "Pines", "Sail", "Belfry", "Fireflies", "Paper", "Graphite"]
INK = "#12234c"
PAPER = "#f7f7f5"


def filename(i, px):
    slug = NAMES[i].lower().replace(" ", "-")
    return OUT / f"{i+1:02}-{slug}-{px}.png"


def font(size, weight=700):
    face = TTFont(ROOT / "site/fonts/figtree.woff2")
    face.flavor = None
    data = BytesIO()
    face.save(data)
    result = ImageFont.truetype(BytesIO(data.getvalue()), size)
    result.set_variation_by_axes([weight])
    return result


def sheets():
    label, num = font(29, 750), font(25)
    big = Image.new("RGB", (680, 1416), PAPER)
    b = ImageDraw.Draw(big)
    small = Image.new("RGB", (616, 748), PAPER)
    s = ImageDraw.Draw(small)
    for x, title, fill, edge, text in [
        (184, "Light", "#e0e3ea", "#cdd1da", "#44516b"),
        (400, "Dark", "#292c35", "#181a23", "#c5cbd8"),
    ]:
        s.text((x + 92, 36), title, INK, font(23), anchor="mm")
        s.rounded_rectangle((x - 8, 64, x + 192, 724), 31, fill, edge)
        for offset, px in [(36, 64), (102, 32), (158, 16)]:
            s.text((x + offset, 98), str(px), text, font(17), anchor="mm")
        for i in range(8):
            y = 154 + i * 75
            for offset, px in [(36, 64), (102, 32), (158, 16)]:
                icon = Image.open(filename(i, px)).convert("RGBA")
                small.paste(icon, (x + offset - px // 2, y - px // 2), icon)

    for i, name in enumerate(NAMES):
        x, y = 181 + (i % 2) * 318, 169 + (i // 2) * 346
        icon = Image.open(filename(i, 512)).convert("RGBA").resize((310, 310), Image.Resampling.LANCZOS)
        big.paste(icon, (x - 155, y - 155), icon)
        length = b.textlength(name, label)
        b.text((x - length / 2 + 20, y + 161), name, INK, label, anchor="lm")
        b.text((x - length / 2 + 6, y + 161), f"{i+1:02}", "#a34035", num, anchor="rm")
        s.text((20, 154 + i * 75), f"{i+1:02}", "#a34035", font(17), anchor="lm")
        s.text((52, 154 + i * 75), name, INK, font(19), anchor="lm")
    big.save(OUT / "contact-large.png", optimize=True)
    small.save(OUT / "contact-small.png", optimize=True)
    small.convert("L").save(OUT / "contact-grey.png", optimize=True)


def collect(work):
    OUT.mkdir(exist_ok=True)
    total, vectors = 0, bytearray()
    # Check the complete Apple size range, including the 256 and 1024 px proofs.
    for px in [16, 32, 64, 128, 256, 512, 1024]:
        mask = Image.open(work / f"choice.lake-{px}.png").getchannel("A").point(lambda a: 255 if a else 0)
        for path in work.glob(f"choice.*-{px}.png"):
            layer = Image.open(path).getchannel("A")
            if ImageChops.subtract(layer, mask).getbbox():
                raise ValueError(f"{path.name} extends beyond the original tile")
    for number, name in enumerate(NAMES, 1):
        key = "choice." + ("lake" if number == 1 else name.lower())
        for px in [16, 32, 64, 128, 512]:
            copyfile(work / f"{key}-{px}.png", filename(number - 1, px))
        folder = work / f"{key}.iconset"
        folder.mkdir(exist_ok=True)
        for pt in [16, 32, 128, 256, 512]:
            for scale, suffix in [(1, ""), (2, "@2x")]:
                copyfile(work / f"{key}-{pt*scale}.png", folder / f"icon_{pt}x{pt}{suffix}.png")
        icns = work / f"{key}.icns"
        run(["iconutil", "-c", "icns", folder, "-o", icns], check=True)
        size = icns.stat().st_size
        print(f"{name:12} {size:8} bytes")
        if number > 1:
            total += size
            for side in [16, 32, 128]:
                svg = (work / f"{key}-{side}.svg").read_bytes()
                vectors.extend(len(svg).to_bytes(4, "big"))
                vectors.extend(svg)
    print(f"Alternates: {total} bytes in ICNS or {len(zlib.compress(vectors, 9))} bytes of compressed SVG")
    source = (ROOT / "art/icon_choices.blood").read_bytes()
    print(f"Blood source: {len(source)} bytes, {len(zlib.compress(source, 9))} bytes compressed")
    sheets()


if __name__ == "__main__":
    with TemporaryDirectory() as temp:
        run(["blood", "run", "--release", "zonu.icon_proofs.main", "--", temp], cwd=ROOT, check=True,
            env={**os.environ, "ZONU_HOME": temp + "/home", "ZONU_NIGHTLY_HOME": temp + "/nightly"})
        collect(Path(temp))
