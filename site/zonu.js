// Whatever changes the to-dos is heard, as in the app. The sounds load as soon as someone is there: a mouse that
// moves or a page that scrolls comes long before the first click. On a phone the first sign may be the tap that rings
// the bell, so there that one sound loads once the page is done. They are decoded on the first user gesture.
const Audio = window.AudioContext || window.webkitAudioContext
const sound = document.querySelector('.sound')
// Whole addresses, because stamp.sh looks for those.
const from = {
  done: '/img/done.m4a', starred: '/img/starred.m4a', unstarred: '/img/unstarred.m4a', added: '/img/added.m4a',
  reopened: '/img/reopened.m4a',
}
const names = Object.keys(from)
const files = {}
const sounds = {}
let context

function load(...some) {
  if (Audio) for (const name of some) files[name] ??= fetch(from[name]).then(r => r.arrayBuffer()).catch(() => null)
}

function wake() {
  if (!Audio) return
  load(...names)
  if (!context) {
    context = new Audio({ latencyHint: 'interactive' })
    for (const name of names) sounds[name] = files[name].then(decode).catch(() => null)
  }
  if (context.state === 'suspended') context.resume()
}

async function decode(bytes) {
  const buffer = await context.decodeAudioData(bytes)
  // Firefox leaves in the silence that the encoder puts first.
  const from = buffer.getChannelData(0).findIndex(level => Math.abs(level) > .005)
  return { buffer, from: Math.max(from, 0) / buffer.sampleRate }
}

async function ring(name) {
  if (sound.ariaPressed !== 'true') return
  wake()
  const it = await sounds[name]
  if (!it || sound.ariaPressed !== 'true') return
  const player = context.createBufferSource()
  player.buffer = it.buffer
  player.connect(context.destination)
  player.start(0, it.from)
}

for (const sign of ['pointermove', 'touchstart', 'scroll']) addEventListener(sign, () => load(...names), { once: true, passive: true })
if (matchMedia('(hover: none)').matches) addEventListener('load', () => load('done'))
for (const gesture of ['pointerdown', 'keydown']) addEventListener(gesture, wake, { once: true })
sound.hidden = !Audio
const first = document.querySelector('.demo .what')
sound.addEventListener('click', () => {
  const on = sound.ariaPressed !== 'true'
  sound.ariaPressed = on
  first.textContent = on ? 'Tick this box and listen' : 'Tick this box'
  first.closest('li').querySelector('.star').ariaLabel = `Star ${first.textContent}`
  if (on) ring('done')
})

function toggleStar(star) {
  const on = star.ariaPressed !== 'true'
  star.ariaPressed = on
  ring(on ? 'starred' : 'unstarred')
}

// The list at the top and the one under Quick Add, whose to-dos come and go.
for (const list of document.querySelectorAll('.todos')) {
  list.addEventListener('change', event => ring(event.target.checked ? 'done' : 'reopened'))
  list.addEventListener('click', event => {
    const star = event.target.closest('.star')
    if (star) toggleStar(star)
  })
}

const boxes = [...document.querySelectorAll('.demo input')]
const stars = document.querySelectorAll('.demo .star')
const title = document.querySelector('.bar .title')
const reset = document.querySelector('.reset')

function updateList() {
  title.textContent = boxes.every(box => box.checked) ? 'All done!' : 'Today'
}

for (const box of boxes) {
  box.checked = false
  box.addEventListener('change', updateList)
}
for (const star of stars) star.dataset.initial = star.ariaPressed
reset.hidden = false
reset.addEventListener('click', () => {
  for (const box of boxes) box.checked = false
  for (const star of stars) star.ariaPressed = star.dataset.initial
  updateList()
  ring('reopened')
})

// Keep the current picture in place until the latest choice is ready to paint.
const scenes = document.querySelector('.scenes')
const wall = document.querySelector('.wall')
const night = wall.firstElementChild
let wanted
scenes.hidden = false
for (const button of scenes.children) {
  const first = button === scenes.firstElementChild
  const image = first ? night.querySelector('img') : new Image()
  image.alt = ''
  function fetchImage() {
    if (!image.src) image.src = button.dataset.src
  }
  button.addEventListener('pointerenter', fetchImage)
  button.addEventListener('focus', fetchImage)
  button.addEventListener('click', async () => {
    wanted = button
    fetchImage()
    try {
      await image.decode()
    } catch {
      image.removeAttribute('src')
      return
    }
    if (wanted !== button) return
    scenes.querySelector('[aria-pressed=true]').ariaPressed = false
    button.ariaPressed = true
    wall.classList.toggle('shade', !first)
    wall.replaceChildren(first ? night : image)
  })
}

// The pictures of the app open over the page. Without this the link shows the bare file.
const zoom = document.querySelector('.zoom')
for (const link of document.querySelectorAll('.window > a')) {
  link.addEventListener('click', event => {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return
    event.preventDefault()
    const image = new Image()
    image.alt = link.firstElementChild.alt
    image.width = link.firstElementChild.width
    image.src = link.href
    zoom.querySelector('img')?.remove()
    zoom.append(image)
    zoom.showModal()
    zoom.scrollTo(0, 0)
  })
}
zoom.addEventListener('click', () => zoom.close())

// The film. Nothing of it is fetched before the click, and closing it ends the download as well.
const film = document.querySelector('.film')
const watch = document.querySelector('.watch')
watch.addEventListener('click', event => {
  if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return
  event.preventDefault()
  film.append(film.querySelector('template').content.cloneNode(true))
  const video = film.querySelector('video')
  // It ends on black. The picture it began with is nicer to stay on.
  video.addEventListener('ended', () => video.load())
  film.showModal()
  // Who wants less motion gets the picture, and the film only by pressing play.
  if (!matchMedia('(prefers-reduced-motion: reduce)').matches) video.play().catch(() => {})
})
film.addEventListener('click', event => { if (event.target === film) film.close() })
film.addEventListener('close', () => {
  const video = film.querySelector('video')
  video.pause()
  video.replaceChildren()
  video.load()
  video.remove()
  // Safari doesn't focus a link that is clicked, so it wouldn't know where to go back to.
  watch.focus({ preventScroll: true })
})
