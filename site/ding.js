// Decode on the first user gesture so the bell is ready for the first tick.
const Audio = window.AudioContext || window.webkitAudioContext
const sound = document.querySelector('.sound')
const file = fetch('/img/ding.m4a').then(r => r.arrayBuffer()).catch(() => null)
let context, bell

function wake() {
  if (!Audio) return
  if (!context) {
    context = new Audio({ latencyHint: 'interactive' })
    bell = file.then(bytes => bytes && context.decodeAudioData(bytes)).catch(() => null)
  }
  if (context.state === 'suspended') context.resume()
}

async function ring() {
  if (sound.ariaPressed !== 'true') return
  wake()
  const buffer = await bell
  if (!buffer || sound.ariaPressed !== 'true') return
  const player = context.createBufferSource()
  player.buffer = buffer
  player.connect(context.destination)
  player.start()
}

addEventListener('pointerdown', wake, { once: true })
addEventListener('keydown', wake, { once: true })
sound.hidden = !Audio
sound.addEventListener('click', () => {
  const on = sound.ariaPressed !== 'true'
  sound.ariaPressed = on
  if (on) ring()
})

// The list at the top and the one under Quick Add, whose to-dos come and go.
for (const list of document.querySelectorAll('.todos')) {
  list.addEventListener('change', event => { if (event.target.checked) ring() })
  list.addEventListener('click', event => {
    const star = event.target.closest('.star')
    if (star) star.ariaPressed = star.ariaPressed !== 'true'
  })
}

const boxes = [...document.querySelectorAll('.demo input')]
const stars = document.querySelectorAll('.demo .star')
const title = document.querySelector('.bar h2')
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
})

// Keep the current picture in place until the latest choice is ready to paint.
const scenes = document.querySelector('.scenes')
const wall = document.querySelector('.wall')
let wanted
scenes.hidden = false
for (const button of scenes.children) {
  const image = new Image()
  image.alt = ''
  function load() {
    if (!image.src) image.src = button.dataset.src
  }
  button.addEventListener('pointerenter', load)
  button.addEventListener('focus', load)
  button.addEventListener('click', async () => {
    wanted = button
    load()
    try {
      await image.decode()
    } catch {
      image.removeAttribute('src')
      return
    }
    if (wanted !== button) return
    scenes.querySelector('[aria-pressed=true]').ariaPressed = false
    button.ariaPressed = true
    wall.classList.toggle('shade', button !== scenes.firstElementChild)
    wall.replaceChildren(image)
  })
}
