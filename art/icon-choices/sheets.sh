#!/bin/bash
# Renders the two review contact sheets for Proposal A:
#   art/icon-choices/out/contact-large.png
#   art/icon-choices/out/contact-small.png
# Uses headless Google Chrome and Zonu's Figtree font, like art/pictures.sh.
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
out="$root/art/icon-choices/out"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

cat > "$work/large.html" <<HTML
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<style>
  @font-face {
    font-family: "Figtree";
    src: url("file://$root/site/fonts/figtree.woff2") format("woff2");
    font-weight: 400 900;
    font-style: normal;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body {
    width: 920px;
    height: 1680px;
    background: #f4f2ec;
    color: #12234c;
    font-family: "Figtree", -apple-system, BlinkMacSystemFont, sans-serif;
    -webkit-font-smoothing: antialiased;
    overflow: hidden;
  }
  .sheet {
    padding: 36px 36px 32px;
  }
  header {
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    margin-bottom: 24px;
    padding-bottom: 16px;
    border-bottom: 1.5px solid #dedad0;
  }
  h1 {
    font-size: 32px;
    font-weight: 830;
    letter-spacing: -0.035em;
  }
  h1 .dot { color: #c6372c; }
  .meta {
    font-size: 16px;
    font-weight: 500;
    color: #556078;
  }
  .grid {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 24px;
  }
  .card {
    background: #ffffff;
    border: 1px solid #e2dfd5;
    border-radius: 22px;
    padding: 20px 20px 18px;
    display: flex;
    flex-direction: column;
    align-items: center;
    box-shadow: 0 2px 10px rgba(18, 35, 76, 0.04);
  }
  .icon-wrap {
    width: 256px;
    height: 256px;
    display: flex;
    align-items: center;
    justify-content: center;
    margin-bottom: 10px;
  }
  .icon-wrap img {
    width: 256px;
    height: 256px;
    display: block;
  }
  .title {
    display: flex;
    align-items: center;
    gap: 9px;
    font-size: 26px;
    font-weight: 780;
    letter-spacing: -0.025em;
    line-height: 1.2;
    color: #12234c;
  }
  .num {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    width: 30px;
    height: 30px;
    border-radius: 999px;
    background: #12234c;
    color: #ffffff;
    font-size: 16px;
    font-weight: 750;
  }
  .badge {
    font-size: 12px;
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    background: #fae8e6;
    color: #b52c22;
    padding: 3px 8px;
    border-radius: 999px;
    margin-left: 2px;
  }
  .sub {
    margin-top: 4px;
    font-size: 15px;
    font-weight: 500;
    color: #5c6578;
    letter-spacing: -0.01em;
  }
</style>
</head>
<body>
<div class="sheet">
  <header>
    <h1>Zonu <span class="dot">·</span> App Icon Choices</h1>
    <div class="meta">Proposal A · 8 candidates (256 px)</div>
  </header>
  <div class="grid">
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/01-night-lake/01-night-lake-512.png" alt=""></div>
      <div class="title"><span class="num">1</span> Night Lake <span class="badge">Default</span></div>
      <div class="sub">Nachtsee · Current icon, unchanged</div>
    </div>
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/02-alpine-dawn/02-alpine-dawn-512.png" alt=""></div>
      <div class="title"><span class="num">2</span> Alpine Dawn</div>
      <div class="sub">Morgensee · First light over the peaks</div>
    </div>
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/03-pine-mist/03-pine-mist-512.png" alt=""></div>
      <div class="title"><span class="num">3</span> Pine Mist</div>
      <div class="sub">Tannennebel · Layered spruce valley</div>
    </div>
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/04-bell/04-bell-512.png" alt=""></div>
      <div class="title"><span class="num">4</span> The Bell</div>
      <div class="sub">Glocke · Brass ribbon &amp; chime rings</div>
    </div>
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/05-paper/05-paper-512.png" alt=""></div>
      <div class="title"><span class="num">5</span> Paper</div>
      <div class="sub">Papier · Plain ruled archival sheet</div>
    </div>
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/06-workbench/06-workbench-512.png" alt=""></div>
      <div class="title"><span class="num">6</span> Workbench</div>
      <div class="sub">Werkbank · Oiled walnut &amp; linen</div>
    </div>
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/07-spark/07-spark-512.png" alt=""></div>
      <div class="title"><span class="num">7</span> Spark</div>
      <div class="sub">Funke · Sunlit celebratory burst</div>
    </div>
    <div class="card">
      <div class="icon-wrap"><img src="file://$out/08-graphite/08-graphite-512.png" alt=""></div>
      <div class="title"><span class="num">8</span> Graphite</div>
      <div class="sub">Graphit · Quiet monochrome lake</div>
    </div>
  </div>
</div>
</body>
</html>
HTML

cat > "$work/small.html" <<HTML
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<style>
  @font-face {
    font-family: "Figtree";
    src: url("file://$root/site/fonts/figtree.woff2") format("woff2");
    font-weight: 400 900;
    font-style: normal;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body {
    width: 1080px;
    height: 1100px;
    background: #f4f2ec;
    color: #12234c;
    font-family: "Figtree", -apple-system, BlinkMacSystemFont, sans-serif;
    -webkit-font-smoothing: antialiased;
    overflow: hidden;
  }
  .sheet { padding: 32px 36px; }
  header {
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    margin-bottom: 22px;
    padding-bottom: 14px;
    border-bottom: 1.5px solid #dedad0;
  }
  h1 {
    font-size: 26px;
    font-weight: 830;
    letter-spacing: -0.03em;
  }
  h1 .dot { color: #c6372c; }
  .meta { font-size: 14px; font-weight: 500; color: #556078; }

  .panel {
    border-radius: 22px;
    padding: 22px 26px 24px;
    margin-bottom: 22px;
    position: relative;
  }
  .panel.light {
    background: linear-gradient(180deg, #dbe5f2 0%, #eef2f6 55%, #e3e6ea 100%);
    border: 1px solid #d0d7e2;
  }
  .panel.dark {
    background: linear-gradient(180deg, #0e1424 0%, #151b26 55%, #1c1f24 100%);
    border: 1px solid #2b313c;
    color: #edf1f7;
  }
  .panel-title {
    font-size: 15px;
    font-weight: 750;
    letter-spacing: 0.02em;
    text-transform: uppercase;
    margin-bottom: 16px;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .panel.light .panel-title { color: #2d3a54; }
  .panel.dark .panel-title { color: #b7c2d6; }
  .panel-title span.hint {
    font-size: 13px;
    font-weight: 500;
    text-transform: none;
    letter-spacing: 0;
    opacity: 0.78;
  }

  .col-headers {
    display: grid;
    grid-template-columns: 96px repeat(8, 1fr);
    align-items: end;
    margin-bottom: 10px;
    padding: 0 14px;
  }
  .col-headers .ch {
    text-align: center;
    font-size: 12px;
    font-weight: 700;
    line-height: 1.25;
  }
  .panel.light .col-headers .ch { color: #26334d; }
  .panel.dark .col-headers .ch { color: #d5dce8; }
  .col-headers .ch span {
    display: block;
    font-size: 11px;
    font-weight: 600;
    opacity: 0.65;
  }

  .dock-row {
    display: grid;
    grid-template-columns: 96px repeat(8, 1fr);
    align-items: center;
    border-radius: 18px;
    padding: 12px 14px;
    margin-bottom: 12px;
  }
  .dock-row:last-child { margin-bottom: 0; }
  .panel.light .dock-row {
    background: rgba(255, 255, 255, 0.68);
    border: 1px solid rgba(255, 255, 255, 0.85);
    box-shadow: 0 6px 20px rgba(20, 35, 65, 0.08), inset 0 1px 0 rgba(255, 255, 255, 0.9);
  }
  .panel.dark .dock-row {
    background: rgba(28, 31, 34, 0.86);
    border: 1px solid rgba(255, 255, 255, 0.12);
    box-shadow: 0 8px 22px rgba(0, 0, 0, 0.42), inset 0 1px 0 rgba(255, 255, 255, 0.08);
  }
  .size-tag {
    font-size: 13px;
    font-weight: 750;
    line-height: 1.25;
  }
  .size-tag small {
    display: block;
    font-size: 11px;
    font-weight: 500;
    opacity: 0.68;
  }
  .cell {
    display: flex;
    justify-content: center;
    align-items: center;
  }
  .cell img { display: block; }
  .px64 { width: 64px; height: 64px; }
  .px32 { width: 32px; height: 32px; }
  .px16 { width: 16px; height: 16px; }
  .loupe16 {
    width: 64px;
    height: 64px;
    image-rendering: pixelated;
  }
</style>
</head>
<body>
<div class="sheet">
  <header>
    <h1>Zonu <span class="dot">·</span> Small Sizes &amp; Dock Contrast</h1>
    <div class="meta">Native 1:1 pixels at 64, 32, 16 px + 4× pixel-grid loupe of 16 px</div>
  </header>

  <section class="panel light">
    <div class="panel-title">Light Dock <span class="hint">Translucent light macOS Dock surface</span></div>
    <div class="col-headers">
      <div></div>
      <div class="ch"><span>1</span>Night Lake</div>
      <div class="ch"><span>2</span>Alpine Dawn</div>
      <div class="ch"><span>3</span>Pine Mist</div>
      <div class="ch"><span>4</span>The Bell</div>
      <div class="ch"><span>5</span>Paper</div>
      <div class="ch"><span>6</span>Workbench</div>
      <div class="ch"><span>7</span>Spark</div>
      <div class="ch"><span>8</span>Graphite</div>
    </div>
    <div class="dock-row">
      <div class="size-tag">64 px<small>Small cut</small></div>
      <div class="cell"><img class="px64" src="file://$out/01-night-lake/01-night-lake-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/02-alpine-dawn/02-alpine-dawn-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/03-pine-mist/03-pine-mist-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/04-bell/04-bell-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/05-paper/05-paper-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/06-workbench/06-workbench-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/07-spark/07-spark-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/08-graphite/08-graphite-64.png"></div>
    </div>
    <div class="dock-row">
      <div class="size-tag">32 px<small>Small cut</small></div>
      <div class="cell"><img class="px32" src="file://$out/01-night-lake/01-night-lake-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/02-alpine-dawn/02-alpine-dawn-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/03-pine-mist/03-pine-mist-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/04-bell/04-bell-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/05-paper/05-paper-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/06-workbench/06-workbench-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/07-spark/07-spark-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/08-graphite/08-graphite-32.png"></div>
    </div>
    <div class="dock-row">
      <div class="size-tag">16 px<small>Tiny cut (1:1)</small></div>
      <div class="cell"><img class="px16" src="file://$out/01-night-lake/01-night-lake-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/02-alpine-dawn/02-alpine-dawn-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/03-pine-mist/03-pine-mist-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/04-bell/04-bell-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/05-paper/05-paper-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/06-workbench/06-workbench-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/07-spark/07-spark-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/08-graphite/08-graphite-16.png"></div>
    </div>
    <div class="dock-row">
      <div class="size-tag">16 px ×4<small>Pixel grid</small></div>
      <div class="cell"><img class="loupe16" src="file://$out/01-night-lake/01-night-lake-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/02-alpine-dawn/02-alpine-dawn-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/03-pine-mist/03-pine-mist-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/04-bell/04-bell-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/05-paper/05-paper-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/06-workbench/06-workbench-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/07-spark/07-spark-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/08-graphite/08-graphite-16.png"></div>
    </div>
  </section>

  <section class="panel dark">
    <div class="panel-title">Dark Dock <span class="hint">Translucent dark macOS Dock (#1c1f22)</span></div>
    <div class="col-headers">
      <div></div>
      <div class="ch"><span>1</span>Night Lake</div>
      <div class="ch"><span>2</span>Alpine Dawn</div>
      <div class="ch"><span>3</span>Pine Mist</div>
      <div class="ch"><span>4</span>The Bell</div>
      <div class="ch"><span>5</span>Paper</div>
      <div class="ch"><span>6</span>Workbench</div>
      <div class="ch"><span>7</span>Spark</div>
      <div class="ch"><span>8</span>Graphite</div>
    </div>
    <div class="dock-row">
      <div class="size-tag">64 px<small>Small cut</small></div>
      <div class="cell"><img class="px64" src="file://$out/01-night-lake/01-night-lake-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/02-alpine-dawn/02-alpine-dawn-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/03-pine-mist/03-pine-mist-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/04-bell/04-bell-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/05-paper/05-paper-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/06-workbench/06-workbench-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/07-spark/07-spark-64.png"></div>
      <div class="cell"><img class="px64" src="file://$out/08-graphite/08-graphite-64.png"></div>
    </div>
    <div class="dock-row">
      <div class="size-tag">32 px<small>Small cut</small></div>
      <div class="cell"><img class="px32" src="file://$out/01-night-lake/01-night-lake-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/02-alpine-dawn/02-alpine-dawn-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/03-pine-mist/03-pine-mist-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/04-bell/04-bell-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/05-paper/05-paper-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/06-workbench/06-workbench-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/07-spark/07-spark-32.png"></div>
      <div class="cell"><img class="px32" src="file://$out/08-graphite/08-graphite-32.png"></div>
    </div>
    <div class="dock-row">
      <div class="size-tag">16 px<small>Tiny cut (1:1)</small></div>
      <div class="cell"><img class="px16" src="file://$out/01-night-lake/01-night-lake-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/02-alpine-dawn/02-alpine-dawn-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/03-pine-mist/03-pine-mist-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/04-bell/04-bell-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/05-paper/05-paper-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/06-workbench/06-workbench-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/07-spark/07-spark-16.png"></div>
      <div class="cell"><img class="px16" src="file://$out/08-graphite/08-graphite-16.png"></div>
    </div>
    <div class="dock-row">
      <div class="size-tag">16 px ×4<small>Pixel grid</small></div>
      <div class="cell"><img class="loupe16" src="file://$out/01-night-lake/01-night-lake-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/02-alpine-dawn/02-alpine-dawn-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/03-pine-mist/03-pine-mist-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/04-bell/04-bell-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/05-paper/05-paper-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/06-workbench/06-workbench-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/07-spark/07-spark-16.png"></div>
      <div class="cell"><img class="loupe16" src="file://$out/08-graphite/08-graphite-16.png"></div>
    </div>
  </section>
</div>
</body>
</html>
HTML

"$chrome" --headless --hide-scrollbars --force-device-scale-factor=1 \
  --default-background-color=00000000 --window-size="920,1680" --allow-file-access-from-files \
  --screenshot="$out/contact-large.png" "file://$work/large.html" 2>/dev/null

"$chrome" --headless --hide-scrollbars --force-device-scale-factor=1 \
  --default-background-color=00000000 --window-size="1080,1100" --allow-file-access-from-files \
  --screenshot="$out/contact-small.png" "file://$work/small.html" 2>/dev/null

ls -lh "$out/contact-large.png" "$out/contact-small.png"
