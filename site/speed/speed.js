// Draws the page about Zonu's speed from /speed.json, which tools/speed.sh writes. What its parts mean is in docs/speed.md.
const $ = (q, from = document) => from.querySelector(q)
const $$ = (q, from = document) => [...from.querySelectorAll(q)]

const BOOKS = [100, 5000]
const NAMES = {
  'launch.ready': 'Open, until finished', 'launch.first': 'Open, until the first picture', 'launch.answer': 'Open, until the first click is answered',
  'launch.ready.seen': 'Until finished, without the allowance', 'launch.first.seen': 'Until the first picture, without the allowance', 'launch.answer.seen': 'Until the first click is answered, without the allowance',
  'input.letter': 'Type a letter', 'input.add': 'Add with Return', 'input.tick': 'Tick off', 'input.search': 'Search as you type', 'input.clear': 'Delete a letter of a search',
  'input.letter.work': 'Type a letter, Zonu’s work', 'input.add.work': 'Add with Return, Zonu’s work', 'input.tick.work': 'Tick off, Zonu’s work', 'input.search.work': 'Search as you type, Zonu’s work', 'input.clear.work': 'Delete a letter of a search, Zonu’s work',
  'scroll.start': 'Until the first step of a scroll is answered', 'scroll.hitch': 'Hitches while scrolling', 'scroll.frame': 'How long a picture stays while scrolling',
  'memory.idle': 'Memory at rest', 'memory.spike': 'Memory at rest, the most in each launch', 'memory.peak': 'Memory, the most since each launch began',
  'memory.typed': 'Memory after keys and clicks, with the listener', 'memory.scrolled': 'Memory after scrolling, with the listener', 'cpu.idle': 'Processor at rest',
}
const KINDS = {
  launch: ['Open', 'Open, with the listener'], first: ['', 'Open, with a click at once'], 'first-blind': ['', 'The same, without the recording'], input: ['', 'Keys and clicks'],
  clock: ['', 'Numbered pictures, for the allowance'], scroll: ['', 'Scroll'], rest: ['Half a minute of doing nothing', ''], warm: ['Warm up', ''], ref: ['Model of the finished window', ''], 'ref-first': ['', 'Model of the list All'], film: ['The filmed launch', ''],
}
const INPUTS = ['letter', 'add', 'tick', 'search', 'clear']
// What ends each step of a launch, and whose time it is.
const STEPS = {
  process: ['macOS starts a new process', 'mac'],
  loaded: ['Libraries are loaded', 'mac'],
  zonu: ['Zonu’s own code begins', 'own'],
  book: ['Zonu opens the file with your to-dos', 'own'],
  motion: ['To-dos are read. Less motion wanted?', 'own'],
  appkit: ['macOS answers, and the app is set up', 'own'],
  draw: ['The window is made and Zonu starts to draw', 'own'],
  window: ['First picture drawn, window told to open', 'own'],
  wall: ['Wallpaper and icons go to the graphics', 'own'],
  'draw-complete': ['Zonu draws the finished picture', 'own'],
  listening: ['Zonu listens for keys', 'own'],
  first: ['The window is on the display', 'wait'],
  ready: ['The finished picture is on the display', 'wait'],
}

const count = n => n.toLocaleString('en-US')
/** With one decimal and a real minus. */
const fine = x => x.toFixed(1).replace('-', '−')
const plain = x => x.toFixed(Math.abs(x) < 10 && x % 1 ? 1 : 0)
const show = (x, unit) => `${plain(x)} ${unit}`
const day = d => new Date(`${d}T00:00Z`).toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' })
const todos = n => `${count(n)} to-dos`

let run, runs

const number = (what, n, build = 'now') => run.numbers.find(x => x.what === what && x.todos === n && x.build === build)
/** The times of the launches that worked. Those that failed count as eight seconds and are the last ones. A slow one that worked may
    have eight seconds, too, once the allowance is on it, so only their number tells them apart. */
const worked = n => n.values.slice(0, n.values.length - n.failed)
/** Whether the quantile `q` is, or is partly worked out from, a launch that failed. */
const lost = (n, q) => Math.ceil(q * (n.values.length - 1)) >= n.values.length - n.failed
const build = name => run.builds.find(b => b.name === name)

function make(name, attrs = {}, ...kids) {
  const e = document.createElement(name)
  for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v)
  e.append(...kids)
  return e
}

function draw(parent, name, attrs = {}, text) {
  const e = document.createElementNS('http://www.w3.org/2000/svg', name)
  for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v)
  if (text !== undefined) e.textContent = text
  parent.append(e)
  return e
}

// ---- The parts all charts share

/** An empty chart as wide as its place, with a scale from `from` to `to` along the bottom. */
function chart(plot, label, height, { from = 0, to, step, unit = 'ms', left = 0, right = 12, top = 0 }) {
  const width = plot.clientWidth
  const svg = draw(plot, 'svg', { viewBox: `0 0 ${width} ${height}`, height, role: 'img', 'aria-label': label })
  const x = v => left + (v - from) / (to - from) * (width - left - right)
  const floor = height - 24
  if (step) {
    while ((to - from) / step * 46 > width - left - right) step *= 2
    for (let v = from; v <= to + 1e-6; v += step) {
      draw(svg, 'line', { class: 'grid', x1: x(v), x2: x(v), y1: top, y2: floor })
      const last = v + step > to + 1e-6
      // The last one has the unit, and room for it.
      if (last || x(to) - x(v) > 64) draw(svg, 'text', { x: x(v), y: height - 6, 'text-anchor': v === from ? 'start' : last ? 'end' : 'middle' }, last ? show(v, unit) : plain(v))
    }
  }
  return { svg, x, width, floor }
}

/** A bar from x1 to x2, round only where the value is. */
function bar(svg, kind, x1, x2, y, h, round = true) {
  const w = Math.max(x2 - x1, 1.5), r = round ? Math.min(4, w, h / 2) : 0
  return draw(svg, 'path', { class: kind, d: `M${x1} ${y}h${w - r}q${r} 0 ${r} ${r}v${h - 2 * r}q0 ${r} ${-r} ${r}h${r - w}z` })
}

/** Shows what lies nearest to the pointer. `spots` are { x, y, value, name }. The tables say the same without a pointer. */
function hover(svg, spots, wide = false) {
  const tip = $('.tooltip')
  const at = e => {
    const box = svg.getBoundingClientRect(), x = e.clientX - box.left, y = e.clientY - box.top
    let best, near = Infinity
    for (const s of spots) {
      const d = Math.hypot(s.x - x, (s.y - y) * (wide ? .05 : 1))
      if (d < near) [best, near] = [s, d]
    }
    if (!best) return
    tip.replaceChildren(make('b', {}, best.value), best.name)
    tip.hidden = false
    tip.style.left = `${Math.max(8, Math.min(e.clientX + 14, innerWidth - tip.offsetWidth - 8))}px`
    tip.style.top = `${Math.max(8, e.clientY - tip.offsetHeight - 14)}px`
  }
  svg.addEventListener('pointermove', at)
  svg.addEventListener('pointerdown', at)
  svg.addEventListener('pointerleave', () => { tip.hidden = true })
}

function legend(plot, entries) {
  plot.append(make('ul', { class: 'legend' }, ...entries.map(([kind, text]) => make('li', {}, make('i', { class: kind }), text))))
}

function table(place, head, rows, name) {
  const row = (cells, tag) => make('tr', {}, ...cells.map((c, i) => make(i ? tag : 'th', i ? {} : { scope: tag === 'th' ? 'col' : 'row' }, c)))
  place.replaceChildren(make('table', {}, make('thead', {}, row(head, 'th')), make('tbody', {}, ...rows.map(r => row(r, 'td')))))
  // Whoever has no pointer has to be able to scroll it, too.
  for (const [k, v] of Object.entries({ tabindex: 0, role: 'region', 'aria-label': name })) place.setAttribute(k, v)
}

function numbers(place, whats, name) {
  const rows = run.numbers.filter(n => whats.includes(n.what)).sort((a, b) => whats.indexOf(a.what) - whats.indexOf(b.what) || a.todos - b.todos || (a.build < b.build ? 1 : -1))
  const old = rows.some(n => n.build !== 'now')
  const exact = x => x == null ? '–' : x.toFixed(Math.abs(x) < 100 ? 1 : 0)
  table(place, ['', ...(old ? ['Version'] : []), 'To-dos', 'Median', '95 % interval', 'Middle half', 'p95', 'p99', 'Least and most', 'Values', 'Launches', 'Failed'], rows.map(n => [
    NAMES[n.what] ?? STEPS[n.what.replace('mark.', '')]?.[0], ...(old ? [build(n.build).commit] : []), count(n.todos), `${exact(n.p50)} ${n.unit}`,
    `${exact(n.lo)} to ${exact(n.hi)}`, `${exact(n.q1)} to ${exact(n.q3)}`, exact(n.p95), exact(n.p99), `${exact(n.min)} to ${exact(n.max)}`, count(n.n), count(n.launches), count(n.failed),
  ]), name)
}

const nice = (v, to) => Math.ceil(v / to) * to

// ---- The charts

function replay() {
  const shot = run.replay.stills
  const film = $('.film'), clock = $('.clock'), strip = $('.strip')
  if (!shot.length) return $('#replay').hidden = true
  // One launch that was filmed, with its own times. Nothing is moved to fit the median. It's finished with the first picture that looks
  // like the window at rest, as any launch here. The film may go on after that.
  const end = shot.findIndex(s => Math.abs(s.at - run.replay.ready) < .02), more = shot.length - 1 - end
  const stills = shot.slice(0, end + 1), ready = stills.at(-1).at
  const images = stills.map(s => make('img', { src: `/${s.image}`, alt: '', width: 1600, height: 1030 }))
  images.at(-1).alt = 'Zonu’s window with a list of made-up to-dos'
  film.replaceChildren(...images)
  const at = t => {
    const n = stills.findLastIndex(s => s.at <= t)
    images.forEach((img, i) => img.classList.toggle('on', i === n))
    clock.textContent = `${Math.round(Math.min(t, ready))} ms`
  }
  at(ready)
  let going
  for (const b of $$('.play')) b.onclick = () => {
    cancelAnimationFrame(going)
    let from
    const next = now => {
      from ??= now
      const t = (now - from) / b.dataset.slow
      at(t)
      if (t < ready) going = requestAnimationFrame(next)
    }
    at(0)
    // Long enough to look at the empty desktop first.
    setTimeout(() => { going = requestAnimationFrame(next) }, 400)
  }
  strip.replaceChildren(
    make('li', {}, make('div'), make('b', {}, '0 ms'), 'You open Zonu'),
    ...stills.map((s, i) => make('li', {}, make('div', {}, make('img', { src: `/${s.image}`, alt: '' })), make('b', {}, `${Math.round(s.at)} ms`), i === stills.length - 1 ? 'Finished, wallpaper and all' : 'The window is there')))
  $('[data-fill=replay]').textContent = `This one took ${plain(ready)} ms, and the median is ${plain(number('launch.ready', 100).p50)}.${more ? ` The film goes on until ${plain(shot.at(-1).at)} ms, but by then the window counts as finished.` : ''}`
}

function scale(plot) {
  const rows = ['input.letter', 'input.add', 'input.tick', 'input.search', 'launch.ready'].map(w => number(w, 100)).filter(Boolean)
  const lines = [[60, 'some notice a wait'], [100, 'feels immediate below'], [400, 'Apple’s goal for iPhone apps']]
  const to = nice(Math.max(420, ...rows.map(r => r.p50 + 40)), 50)
  const top = 66, each = 50
  const { svg, x, floor } = chart(plot, `Medians in ms: ${rows.map(r => `${NAMES[r.what]} ${plain(r.p50)}`).join(', ')}. Landmarks at 60, 100 and 400 ms.`, top + rows.length * each + 30, { to, step: 50, top })
  lines.forEach(([v, text], i) => {
    const y = 14 + i * 20, end = v > to / 2
    draw(svg, 'line', { class: 'ref', x1: x(v), x2: x(v), y1: y - 10, y2: floor })
    draw(svg, 'text', { x: x(v) + (end ? -7 : 7), y, 'text-anchor': end ? 'end' : 'start', style: 'paint-order: stroke; stroke: var(--card); stroke-width: 6px' }, `${v} ms: ${text}`)
  })
  rows.forEach((r, i) => {
    const y = top + i * each
    bar(svg, 'own', x(0), x(r.p50), y + 24, 16)
    // Above its bar, where there's room for it on any phone, and readable where a line crosses it.
    const t = draw(svg, 'text', { class: 'name', x: 0, y: y + 17 }, `${NAMES[r.what]} · ${show(r.p50, 'ms')}`)
    t.style.cssText = 'paint-order: stroke; stroke: var(--card); stroke-width: 6px'
  })
  hover(svg, rows.map((r, i) => ({ x: x(r.p50 / 2), y: top + 32 + i * each, value: show(r.p50, 'ms'), name: `${NAMES[r.what]}, 95 % interval ${plain(r.lo)} to ${plain(r.hi)}` })))
}

function phases(plot, place) {
  const steps = [], known = run.replay.marks.filter(m => STEPS[m.name])
  let from = 0
  for (const m of known) {
    // Steps too short to see are drawn with the next one.
    if (m.at - from >= 2 || m === known.at(-1)) { steps.push({ ...m, from }); from = m.at }
  }
  legend(plot, [['mac', 'macOS starts the program'], ['own', 'Zonu, and macOS on its behalf'], ['wait', 'On the way to the display']])
  const to = nice(from, 50), each = 44
  const { svg, x, width } = chart(plot, `A launch of ${plain(from)} ms in steps: ${steps.map(s => `${STEPS[s.name][0]}, ${plain(s.at - s.from)} ms`).join('; ')}.`, steps.length * each + 34, { to, step: 50 })
  steps.forEach((s, i) => {
    const y = i * each, [text, kind] = STEPS[s.name]
    const t = draw(svg, 'text', { y: y + 15 })
    t.innerHTML = '<tspan class="name"></tspan><tspan class="value" dx="7"></tspan>'
    t.firstChild.textContent = text
    t.lastChild.textContent = show(s.at - s.from, 'ms')
    // Beside its bar where there's room, otherwise as far right as fits.
    t.setAttribute('x', Math.max(0, Math.min(x(s.from), width - t.getComputedTextLength() - 8)))
    t.style.cssText = 'paint-order: stroke; stroke: var(--card); stroke-width: 5px'
    bar(svg, kind, x(s.from), x(s.at), y + 21, 14)
  })
  hover(svg, steps.map((s, i) => ({ x: x((s.from + s.at) / 2), y: i * each + 26, value: show(s.at - s.from, 'ms'), name: `${STEPS[s.name][0]}, ${plain(s.from)} to ${plain(s.at)} ms` })))
  numbers(place, Object.keys(STEPS).map(s => `mark.${s}`), 'Steps of a launch, in ms after the request')
}

function launches(plot, place) {
  const rows = BOOKS.map(b => number('launch.ready', b))
  // Those that failed would squeeze all others into a corner. They are named instead.
  const all = rows.flatMap(worked), BIN = 5
  if (!all.length) return true
  const from = Math.floor(Math.min(...all) / 20) * 20, to = nice(Math.max(...all) + 1, 20)
  const each = 178
  const { svg, x, width } = chart(plot, rows.map(r => `${todos(r.todos)}: ${r.n} launches, ${r.failed || 'none'} of them failed, from ${plain(r.min)} to ${plain(worked(r).at(-1) ?? r.max)} ms, median ${plain(r.p50)}.`).join(' '), rows.length * each + 30, { from, to, step: 20 })
  const spots = []
  rows.forEach((r, i) => {
    const top = i * each, base = top + 104
    const bins = {}
    for (const v of worked(r)) bins[Math.floor(v / BIN)] = (bins[Math.floor(v / BIN)] ?? 0) + 1
    const most = Math.max(...Object.values(bins))
    const edge = v => Math.min(x(v), width)
    draw(svg, 'rect', { class: 'band', x: edge(r.lo), width: Math.max(edge(r.hi) - edge(r.lo), 1), y: top + 28, height: 130 })
    for (const [b, n] of Object.entries(bins)) {
      const h = n / most * 62, w = Math.max(x(BIN) - x(0) - 2, 1), r2 = Math.min(3, w / 2, h)
      const left = x(b * BIN) + 1
      draw(svg, 'path', { class: 'was', d: `M${left} ${base}v${r2 - h}q0 ${-r2} ${r2} ${-r2}h${w - 2 * r2}q${r2} 0 ${r2} ${r2}v${h - r2}z` })
    }
    draw(svg, 'line', { class: 'axis', x1: 0, x2: width, y1: base, y2: base })
    worked(r).forEach((v, k) => {
      // Spread by the golden ratio, so that neighbours don't lie on each other. The height means nothing.
      const y = base + 12 + (k * .618 % 1) * 38
      draw(svg, 'circle', { class: 'own dot', cx: x(v), cy: y, r: 4.5 })
      spots.push({ x: x(v), y, value: `${v.toFixed(1)} ms`, name: `One launch with ${todos(r.todos)}` })
    })
    draw(svg, 'line', { class: 'middle', x1: edge(r.p50), x2: edge(r.p50), y1: top + 28, y2: top + 158 })
    const title = draw(svg, 'text', { class: 'name', x: 0, y: top + 16 }, `${todos(r.todos)}, ${r.n} launches${r.failed ? `, ${r.failed} failed` : ''}`)
    const label = draw(svg, 'text', { class: 'value', y: top + 16 }, `median ${show(r.p50, 'ms')}`)
    label.setAttribute('x', Math.max(title.getComputedTextLength() + 14, Math.min(x(r.p50) + 6, width - label.getComputedTextLength())))
    if (r.p95 != null && !lost(r, .95)) {
      draw(svg, 'line', { class: 'ref', x1: x(r.p95), x2: x(r.p95), y1: top + 40, y2: top + 158 })
      const end = x(r.p95) > width - 90
      draw(svg, 'text', { x: x(r.p95) + (end ? -6 : 6), y: top + 50, 'text-anchor': end ? 'end' : 'start' }, `p95 ${show(r.p95, 'ms')}`)
    }
  })
  hover(svg, spots)
  numbers(place, ['launch.ready', 'launch.ready.seen', 'launch.first', 'launch.first.seen', 'launch.answer', 'launch.answer.seen'], 'Launch times')
}

function shares(plot) {
  if (!number('launch.ready', 100, 'before')) return true
  legend(plot, [['own', `${build('now').version}, ${build('now').commit}`], ['was', `${build('before').version}, ${build('before').commit}`]])
  for (const b of BOOKS) {
    const pair = ['before', 'now'].map(name => number('launch.ready', b, name))
    const all = pair.flatMap(worked)
    if (!all.length) continue
    const from = Math.floor(Math.min(...all) / 20) * 20, to = nice(Math.max(...all) + 1, 20)
    const H = 210, top = 34
    const { svg, x, width, floor } = chart(plot, `${todos(b)}: median ${plain(pair[0].p50)} ms before and ${plain(pair[1].p50)} ms now.`, H, { from, to, step: 20, left: 46, top })
    const y = q => floor - q * (floor - top)
    draw(svg, 'text', { class: 'name', x: 0, y: 14 }, todos(b))
    for (const q of [0, .5, .95]) {
      draw(svg, 'line', { class: q ? 'grid' : 'axis', x1: 46, x2: width - 12, y1: y(q), y2: y(q) })
      draw(svg, 'text', { x: 38, y: y(q) + 5, 'text-anchor': 'end' }, `${q * 100} %`)
    }
    const spots = []
    pair.forEach((n, k) => {
      let d = `M${x(from)} ${y(0)}`
      worked(n).forEach((v, i) => {
        d += `H${x(v)}V${y((i + 1) / n.n)}`
        spots.push({ x: x(v), y: y((i + 1) / n.n), value: `${plain((i + 1) / n.n * 100)} % within ${v.toFixed(1)} ms`, name: `${k ? 'Now' : 'Before'}, ${todos(b)}` })
      })
      draw(svg, 'path', { class: `line ${k ? '' : 'old'}`, d: `${d}H${x(to)}` })
    })
    hover(svg, spots)
  }
}

function input(plot, place) {
  legend(plot, [['mac', 'Until Zonu takes it'], ['own', 'Zonu, until it hands over the picture'], ['wait', 'Graphics and display'], ['mid', 'Median']])
  const rows = INPUTS.slice(0, 4).flatMap(k => BOOKS.map(b => ({ k, b, all: number(`input.${k}`, b), part: run.splits.find(s => s.what === k && s.todos === b && s.build === 'now') })))
  const to = nice(Math.max(...rows.map(r => Math.max(r.all.p50, r.part.queue + r.part.own + r.part.mac))) + 6, 10)
  const parts = p => `${p.queue.toFixed(1)} ms until Zonu takes it, ${p.own.toFixed(1)} until it hands over the picture, ${p.mac.toFixed(1)} until the display has it`
  const { svg, x } = chart(plot, rows.map(r => `${NAMES[`input.${r.k}`]} with ${todos(r.b)}: median ${plain(r.all.p50)} ms, of it ${parts(r.part)}.`).join(' '), rows.length * 27 + 4 * 26 + 30, { to, step: 10, left: 52, right: 46 })
  let y = 0
  const spots = []
  for (const r of rows) {
    if (r.b === BOOKS[0]) { draw(svg, 'text', { class: 'name', x: 0, y: y + 16 }, NAMES[`input.${r.k}`]); y += 24 }
    draw(svg, 'text', { x: 44, y: y + 13, 'text-anchor': 'end' }, count(r.b))
    const { queue, own, mac } = r.part, sum = queue + own + mac
    if (queue >= .5) bar(svg, 'mac', x(0), x(queue) - 1, y, 17, false)
    bar(svg, 'own', x(queue), x(queue + own) - 1, y, 17, false)
    bar(svg, 'wait', x(queue + own) + 1, x(sum), y, 17)
    // The bar is a mean and the number a median, so the median has a mark of its own.
    draw(svg, 'rect', { class: 'mid', x: x(r.all.p50) - 1.5, width: 3, y: y - 3, height: 23 })
    draw(svg, 'text', { class: 'value', x: Math.max(x(sum), x(r.all.p50)) + 8, y: y + 13 }, plain(r.all.p50))
    spots.push({ x: x(sum / 2), y: y + 8, value: show(r.all.p50, 'ms'), name: `Median. ${NAMES[`input.${r.k}`]} with ${todos(r.b)}. The ${count(r.part.n)} in the middle took ${sum.toFixed(1)} ms on average: ${parts(r.part)}.` })
    y += r.b === BOOKS[0] ? 23 : 30
  }
  hover(svg, spots)
  numbers(place, INPUTS.flatMap(k => [`input.${k}`, `input.${k}.work`]), 'Keys and clicks')
  const all = run.answered.filter(a => a.build === 'now' && INPUTS.includes(a.what)), sum = f => all.reduce((n, a) => n + a[f], 0)
  const n = number('input.letter', 100)
  $('[data-fill=answered]').textContent = `Of ${count(sum('planned'))} planned keys and clicks, ${sum('unseen') ? `${count(sum('unseen'))} are unknown, because Zonu crashed or hung and took the notes along, ` : ''}${sum('missing') ? count(sum('missing')) : 'none'} went without an answer we could time, and ${sum('shared') ? count(sum('shared')) : 'none'} had to share a picture with another.`
  $('[data-fill=input]').textContent = `Medians with 100 and with 5,000 to-dos, from ${count(n.launches)} ${n.launches === 1 ? 'launch' : 'launches'} each. The black or white mark and the number beside it are the median. The bar is something else: the mean of the fifth in the middle, because the parts of a mean add up. So it can end a little before or behind the mark.`
  const seen = run.changes.filter(c => c.build === 'now'), total = f => seen.reduce((n, c) => n + c[f], 0)
  $('[data-fill=changes]').textContent = `In the launches with numbered pictures the recording looked at ${count(total('n'))} of these pictures, and ${total('n') === total('changed') ? 'every one' : count(total('changed'))} showed something new.`
}

function scroll(plot, place) {
  const s = run.scrolls.find(s => s.build === 'now' && s.todos === 5000), H = 170, floor = H - 24, top = 24, late = s.step * 1.5
  const most = Math.max(...s.stayed, s.step * 2.2)
  const total = s.stayed.reduce((a, b) => a + b, 0)
  const { svg, x, width } = chart(plot, `${s.stayed.length} pictures in ${plain(total / 1000)} seconds. ${s.stayed.filter(v => v > late).length} of them stayed longer than ${late.toFixed(1)} ms.`, H, { to: Math.round(total / 1000), step: 1, unit: 's', top })
  const y = v => floor - v / most * (floor - top)
  let at = 0, d = ''
  const spots = [], long = []
  for (const v of s.stayed) {
    const left = x(at / 1000), right = x((at + v) / 1000)
    if (v > late) long.push([left, right, v])
    else d += `M${left} ${floor}V${y(v)}H${right - Math.min(1, (right - left) / 3)}V${floor}z`
    spots.push({ x: (left + right) / 2, y: y(v), value: `${v.toFixed(1)} ms`, name: `${(at / 1000).toFixed(2)} s after the start` })
    at += v
  }
  draw(svg, 'path', { class: 'own', d })
  for (const [left, right, v] of long) {
    draw(svg, 'rect', { class: 'wait', x: left, width: Math.max(right - left, 3), y: y(v), height: floor - y(v) })
    if (long.length < 6) draw(svg, 'text', { class: 'value', x: Math.min(left, width - 50), y: y(v) - 6 }, `${v.toFixed(1)} ms`)
  }
  draw(svg, 'line', { class: 'ref', x1: 0, x2: width, y1: y(late), y2: y(late) })
  draw(svg, 'text', { x: 0, y: y(late) - 8 }, `${late.toFixed(1)} ms, one and a half refreshes`)
  hover(svg, spots, true)
  numbers(place, ['scroll.start', 'scroll.hitch', 'scroll.frame'], 'Scrolling')
  const h = number('scroll.hitch', 5000), few = number('scroll.hitch', 100)
  $('[data-fill=scroll]').textContent = `The display can take a new picture every ${s.step.toFixed(1)} ms. In a typical second of scrolling through 5,000 to-dos, pictures came ${show(h.p50, 'ms')} late altogether, and through 100 to-dos ${show(few.p50, 'ms')}. Before that, the first step took ${show(number('scroll.start', 5000).p50, 'ms')} to be answered, and ${show(number('scroll.start', 100).p50, 'ms')} with 100 to-dos.`
  $('[data-fill=frames]').textContent = `${run.scrolls.filter(s => s.build === 'now').toSorted((a, b) => a.todos - b.todos).map(s => `${count(s.pictures)} pictures in ${count(s.scrolls)} scrolls with ${todos(s.todos)}, ${count(s.late)} came late`).join('. Of ')}.`
}

function memory(plot, place) {
  const now = build('now'), mb = b => `${(b / 1e6).toFixed(1)} MB`
  $('#tiles').replaceChildren(...[
    ['to download', mb(now.dmg_bytes)], ['is all of the app', mb(now.app_bytes)],
    [`of memory at rest, the median of ${count(number('memory.idle', 100).launches)} launches, and ${show(number('memory.idle', 5000).p50, 'MB')} with 5,000 to-dos`, show(number('memory.idle', 100).p50, 'MB')],
    ['of one processor core at rest', `${number('cpu.idle', 100).p50.toFixed(1)} %`],
  ].map(([k, v]) => make('div', {}, make('dt', {}, k), make('dd', {}, v))))
  const range = b => `${plain(number('memory.idle', b).min)} to ${show(number('memory.idle', b).max, 'MB')}`, spike = b => number('memory.spike', b)
  $('[data-fill=memory]').textContent = `So “at rest” differs from launch to launch: from ${range(100)} with 100 to-dos, and from ${range(5000)} with 5,000. In the last 20 seconds a typical launch reached ${show(spike(100).p50, 'MB')} and ${show(spike(5000).p50, 'MB')} at its highest, and the highest we saw in any was ${show(Math.max(spike(100).max, spike(5000).max), 'MB')}. Since it began, a typical launch had needed up to ${show(number('memory.peak', 100).p50, 'MB')} and ${show(number('memory.peak', 5000).p50, 'MB')}.`
  const traces = BOOKS.map(b => run.traces.find(t => t.build === 'now' && t.todos === b))
  const H = 230, top = 12, most = nice(Math.max(...traces.flatMap(t => t.mb)), 100)
  legend(plot, [['own', todos(100)], ['wait', todos(5000)]])
  const { svg, x, width, floor } = chart(plot, traces.map(t => `${todos(t.todos)}: at most ${plain(Math.max(...t.mb))} MB, at the end ${plain(t.mb.at(-1))} MB.`).join(' '), H, { to: 30, step: 5, unit: 's', left: 56, top })
  const y = v => floor - v / most * (floor - top)
  for (let v = 0; v <= most; v += 100) {
    draw(svg, 'line', { class: v ? 'grid' : 'axis', x1: 56, x2: width - 12, y1: y(v), y2: y(v) })
    draw(svg, 'text', { x: 50, y: y(v) + 5, 'text-anchor': 'end' }, v ? `${v} MB` : 0)
  }
  const spots = []
  traces.forEach((t, k) => {
    draw(svg, 'path', { class: `line ${k ? 'more' : ''}`, d: t.mb.map((v, i) => `${i ? 'L' : 'M'}${x(Math.min(i * t.step / 1000, 30))} ${y(v)}`).join('') })
    t.mb.forEach((v, i) => spots.push({ x: x(i * t.step / 1000), y: y(v), value: show(v, 'MB'), name: `${todos(t.todos)}, after ${i * t.step / 1000} s` }))
  })
  hover(svg, spots)
  numbers(place, ['memory.idle', 'memory.spike', 'memory.peak', 'cpu.idle', 'memory.typed', 'memory.scrolled'], 'Memory and processor')
}

function gains(plot, place) {
  if (!run.gains.length) return true
  const order = Object.keys(NAMES), all = run.gains.toSorted((a, b) => order.indexOf(a.what) - order.indexOf(b.what) || a.todos - b.todos)
  $('[data-fill=gains]').textContent = `${build('now').version} (${build('now').commit}) against ${build('before').version} (${build('before').commit})`
  const rows = all.filter(g => g.share != null && /^(launch.ready|input.\w+|memory.idle)$/.test(g.what))
  if (!rows.length) return true
  const most = nice(Math.max(...rows.flatMap(g => [Math.abs(g.share_lo), Math.abs(g.share_hi)]), 5), 10)
  const each = 40
  const { svg, x, width, floor } = chart(plot, rows.map(g => `${NAMES[g.what]} with ${todos(g.todos)}: ${g.sure ? `${plain(g.share)} %, between ${plain(g.share_lo)} and ${plain(g.share_hi)}` : 'no clear change'}.`).join(' '), rows.length * each + 34, { from: -most, to: most, step: most / 2, unit: '%', left: 8 })
  draw(svg, 'line', { class: 'axis', x1: x(0), x2: x(0), y1: 0, y2: floor })
  const spots = []
  rows.forEach((g, i) => {
    const y = i * each, [a, m, b] = [g.share_lo, g.share, g.share_hi].map(x)
    const t = draw(svg, 'text', { class: 'name', x: 0, y: y + 14 }, `${NAMES[g.what]}, ${todos(g.todos)}`)
    t.style.cssText = 'paint-order: stroke; stroke: var(--card); stroke-width: 5px'
    draw(svg, 'line', { class: `span ${g.sure ? '' : 'unsure'}`, x1: a, x2: b, y1: y + 27, y2: y + 27 })
    draw(svg, 'circle', { class: g.sure ? 'own' : 'open', cx: m, cy: y + 27, r: 5.5 })
    const label = draw(svg, 'text', { class: 'value', x: width, y: y + 14, 'text-anchor': 'end' }, g.sure ? `${g.diff > 0 ? '+' : '−'}${plain(Math.abs(g.share))} %` : 'can’t tell')
    if (!g.sure) label.classList.remove('value')
    spots.push({ x: m, y: y + 27, value: `${plain(g.before)} → ${show(g.now, g.unit)}`, name: `${NAMES[g.what]}, ${todos(g.todos)}. The difference is between ${g.lo.toFixed(1)} and ${g.hi.toFixed(1)} ${g.unit}.` })
  })
  hover(svg, spots)
  table(place, ['', 'To-dos', 'Unit', 'Before', 'Now', 'Difference', '95 % interval', 'In %', 'Interval in %', 'Changed?'], all.map(g => [NAMES[g.what], count(g.todos), g.unit, g.before.toFixed(1), g.now.toFixed(1), g.diff.toFixed(1), `${g.lo.toFixed(1)} to ${g.hi.toFixed(1)}`, ...(g.share == null ? ['–', '–'] : [g.share.toFixed(1), `${g.share_lo.toFixed(1)} to ${g.share_hi.toFixed(1)}`]), !g.sure ? 'can’t tell' : g.main ? 'yes' : 'seems so']), 'Differences between the versions')
}

function releases(plot) {
  // Only what the same test measured on the same kind of Mac can stand side by side.
  const alike = runs.filter(r => r.method === run.method && r.machine.model === run.machine.model && r.machine.macos === run.machine.macos && Math.abs(r.machine.step - run.machine.step) < .1)
  const points = []
  for (const r of alike) for (const name of ['before', 'now']) {
    const b = r.builds.find(b => b.name === name), n = r.numbers.find(n => n.what === 'launch.ready' && n.todos === 100 && n.build === name)
    if (b && n && !(name === 'before' && points.some(p => p.commit === b.commit))) points.push({ ...b, ...n, id: name === 'now' ? r.id : null })
  }
  const caption = $('[data-fill=releases]')
  caption.textContent = points.length > 1 ? 'Medians with 100 to-dos, and their 95 % interval, on the same kind of Mac with the same macOS. Only versions measured in the same run are compared as such.' : 'So far, one version has been measured. The next one will stand beside it here.'
  if (points.length < 2) return
  const H = 250, top = 26, most = nice(Math.max(...points.map(p => p.hi)), 100)
  const { svg, width } = chart(plot, points.map(p => `${p.version} ${p.commit}: ${plain(p.p50)} ms.`).join(' '), H, { to: 1, left: 56, top })
  const floor = H - 44, y = v => floor - v / most * (floor - top), slot = Math.min((width - 66) / points.length, 170)
  for (let v = 0; v <= most; v += 100) {
    draw(svg, 'line', { class: v ? 'grid' : 'axis', x1: 56, x2: width, y1: y(v), y2: y(v) })
    draw(svg, 'text', { x: 50, y: y(v) + 5, 'text-anchor': 'end' }, v ? `${v} ms` : 0)
  }
  hover(svg, points.map((p, i) => {
    const x = 56 + slot * (i + .5)
    draw(svg, 'line', { class: 'span', x1: x, x2: x, y1: y(p.lo), y2: y(p.hi) })
    draw(svg, 'circle', { class: 'own', cx: x, cy: y(p.p50), r: 6 })
    draw(svg, 'text', { class: 'value', x: x + 12, y: y(p.p50) + 5 }, plain(p.p50))
    draw(svg, 'text', { class: 'name', x, y: H - 24, 'text-anchor': 'middle' }, p.version)
    draw(svg, 'text', { x, y: H - 7, 'text-anchor': 'middle' }, p.commit)
    return { x, y: y(p.p50), value: show(p.p50, 'ms'), name: `${p.version}, ${p.commit}, ${day(p.date)}` }
  }))
}

// ---- The words with numbers in them

function words() {
  const { machine: m, quiet: q, offset: o } = run, now = build('now')
  const fill = (name, text) => $$(`[data-fill=${name}]`).forEach(e => { e.textContent = text })
  for (const e of $$('[data-n]')) {
    const [what, n, field = 'p50'] = e.dataset.n.split(' ')
    e.textContent = field === 'n' ? count(number(what, +n).n) + ' launches' : plain(number(what, +n)[field])
  }
  for (const e of $$('[data-p95]')) {
    const [what, n] = e.dataset.p95.split(' '), p95 = number(what, +n).p95
    e.textContent = p95 == null ? '' : lost(number(what, +n), .95) ? 'The estimated 95th percentile reaches the launches that failed.' : `The estimated 95th percentile was ${show(p95, 'ms')}.`
  }
  fill('where', `Version ${now.version}, commit ${now.commit}, 100 to-dos, on a ${m.name} with ${m.chip} and macOS ${m.macos.split(' ')[0]}, ${day(run.date)}.`)
  fill('version', now.version)
  fill('allowance', plain(o.mid))
  const ready = number('launch.ready', 100)
  fill('failed', ready.failed ? `Zonu failed in ${count(ready.failed)} of these ${count(ready.launches)} launches, and as a penalty each of these counts as eight seconds.` : `Zonu failed in none of these ${count(ready.launches)} launches.`)
  const sum = f => run.outcomes.reduce((n, o) => n + o[f], 0)
  fill('outcomes', `Of all ${count(sum('launches'))} launches behind this page, of every kind and version, ${sum('failed') ? `${count(sum('failed'))} failed, ${sum('timeouts') ? count(sum('timeouts')) : 'none'} of them because the time was up` : 'none failed'}.`)
  table($('#outcomes'), ['', 'Version', 'To-dos', 'Planned', 'Counted', 'Failed', 'Of them, time was up', 'What happened'], run.outcomes.toSorted((a, b) => (a.build < b.build ? 1 : a.build > b.build ? -1 : 0)).map(o => [
    KINDS[o.kind]?.[+o.listener] || o.kind, build(o.build).commit, count(o.todos), count(o.planned), count(o.launches), `${count(o.failed)} (${plain(o.failed / Math.max(o.launches, 1) * 100)} %)`, count(o.timeouts), o.why.join('; ') || '–']), 'What became of every launch')
  fill('source', now.source === 'released' ? 'This image was the released one.' : 'This image was built by the test from the version’s code. It isn’t one that was offered for download.')
  // Only then is the listener's program another one.
  fill('heard', now.heard_sha256 === now.exe_sha256 ? '' : 'macOS keeps the listener out of this version, because Apple’s hardened runtime protects it. So launches with the listener opened a copy of it, signed again without that. Everything timed from outside alone opened the version itself. What the listener costs has any effect of the other signature in it.')
  const more = q.attempts - q.launches
  const WHY = { used: 'somebody used the Mac', busy: 'something else kept it busy', running: 'another Zonu was open', wrong: 'the test itself didn’t work' }
  fill('quiet', `This time ${more ? `${count(more)} of ${count(q.attempts)} launches don’t count: ${run.excluded.map(e => `${count(e.n)} because ${WHY[e.why] ?? e.why}${e.failed ? ` (Zonu failed in ${count(e.failed)} of them as well)` : ''}`).join(', ')}` : `all ${count(q.launches)} launches count`}. Beside Zonu, everything else kept a median of ${q.beside_mid.toFixed(1)} of the ${m.cores} processor cores busy, and at most ${q.beside_most.toFixed(1)}.`)
  const within = run.watching.filter(w => w.within).length, all = run.watching.length, bound = run.watching[0]?.bound
  fill('watching', `We allowed ${bound} ms for either, one refresh of the display. ${within === all ? `All ${all} differences are surely within that.` : `${within || 'None'} of ${all} differences ${within === 1 ? 'is' : 'are'} surely within that. For the others we can’t tell.`} The recording is judged by the answer to the first click, and that by Metal. Launches in which Metal had no time for it, or in which Zonu failed, are missing from the comparison.`)
  table($('#costs'), ['What it costs', 'Version', 'To-dos', 'Difference', '95 % interval', `Within ${bound} ms?`, 'Launches without', 'missing', 'Launches with', 'missing'], run.watching.map(w => [
    w.what === 'eye' ? 'Recording' : 'Listener', build(w.build).commit, count(w.todos), `${fine(w.diff)} ms`, `${fine(w.lo)} to ${fine(w.hi)}`, w.within ? 'yes' : 'can’t tell', count(w.without), count(w.without_missing), count(w.with), count(w.with_missing)]), 'What watching costs')
  const early = o.early.toSorted((a, b) => a - b)
  fill('offset', `macOS’ screen recording and Metal both have a time for each picture, and once Zonu is running Metal’s is ${o.mid.toFixed(1)} ms later (${o.lo.toFixed(1)} to ${o.hi.toFixed(1)}). To find out, the listener painted a number into ${count(o.n + o.missing)} pictures. ${o.missing ? count(o.missing) : 'None'} had no match, and ${count(o.same)} agree to a millisecond. A launch is timed by the recording, and we add those ${o.mid.toFixed(1)} ms as an allowance: ${plain(number('launch.ready.seen', 100).p50)} ms become ${plain(number('launch.ready', 100).p50)}.`)
  fill('early', `That’s an estimate and not a measurement, because the first pictures of a launch carry no number. The intervals only say what chance may do, and not whether the allowance fits. ${early.length ? `A hint: when the first click was answered, Metal’s time was between ${fine(early[0])} and ${fine(early.at(-1))} ms after the recording’s, though these may be two different pictures. ${early.at(-1) <= o.mid + 1 ? `If that’s right, a launch is given up to ${plain(o.mid - early[0])} ms too long, and not too short.` : `If that’s right, a launch may be given up to ${plain(early.at(-1) - o.mid)} ms too short.`}` : ''} A difference between two versions in milliseconds isn’t touched by it.`)
  const blunt = BOOKS.filter(b => !number('launch.ready', b).sharp)
  fill('sharp', blunt.length ? `We aimed at an interval within 5 % of the median. With ${blunt.map(todos).join(' and with ')} it’s wider.` : 'For the launches the interval is within 5 % of the median, as we aimed for.')
  for (const [name, file] of [['samples', 0], ['events', 1], ['notes', 2]]) $(`[data-file=${name}]`).href = `/${run.files[file]}`
  $('#facts').replaceChildren(...[
    ['Mac', `${m.name} (${m.model}), ${m.chip}, ${m.cores} cores, ${m.memory_gb} GB of memory`],
    ['macOS', m.macos], ['Display', `${m.display}, a picture every ${m.step.toFixed(2)} ms while scrolling`],
    ['When', `${day(run.date)}, ${run.minutes} minutes, seed ${run.seed}`],
    ['Made with', `${run.tools.blood}, ${run.tools.clang}, ${run.tools.sdk}. The test itself is commit ${run.tools.harness.slice(0, 7)}${/ (.+)/.exec(run.tools.harness)?.[0] ?? ''}, method ${run.method}`],
    ...run.builds.map(b => [`Zonu ${b.version}${b.name === 'now' ? '' : ', to compare with'}`, `Commit ${b.commit} of ${day(b.date)}, program SHA-256 ${b.exe_sha256}, ${b.heard_sha256 === b.exe_sha256 ? '' : `copy for the listener ${b.heard_sha256}, `}disk image ${b.dmg_sha256}`]),
  ].flatMap(([k, v]) => [make('dt', {}, k), make('dd', {}, v)]))
}

/** The run in the address: #VERSION-COMMIT is the last one of that version, #VERSION-COMMIT-EXPERIMENT exactly that one. */
const asked = () => {
  const wanted = location.hash.slice(1)
  return runs.findLast(r => r.id === wanted || `${r.id}-${r.experiment}` === wanted)
}

function render() {
  run = asked() ?? runs.findLast(r => !r.placeholder) ?? runs.at(-1)
  $('#placeholder').hidden = !run?.placeholder
  $('#none').hidden = !!run
  for (const e of $$('.data')) e.hidden = !run
  if (!run) return
  words()
  replay()
  charts()
}

function charts() {
  for (const [id, f] of Object.entries({ scale, phases, launches, shares, input, scroll, memory, gains, releases })) {
    const figure = $(`#${id}`), plot = $('.plot', figure)
    figure.hidden = false
    plot.replaceChildren()
    figure.hidden = f(plot, $('.table', figure)) === true
  }
}

try {
  runs = (await (await fetch('/speed.json')).json()).runs
} catch {
  runs = []
}
render()
if (asked()) scrollTo(0, 0)
addEventListener('hashchange', () => { if (asked()) render() })
let width = innerWidth
addEventListener('resize', () => { if (innerWidth !== width && run) { width = innerWidth; charts() } })
