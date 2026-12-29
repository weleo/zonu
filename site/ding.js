// The bell. Decoded ahead of time, so it sounds the moment a box is ticked.
const Audio = window.AudioContext || window.webkitAudioContext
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
  wake()
  const sound = await bell
  if (!sound) return
  const player = context.createBufferSource()
  player.buffer = sound
  player.connect(context.destination)
  player.start()
}

// Browsers allow sound only after a first touch or key, so get ready on the way down.
addEventListener('pointerdown', wake, { once: true })
addEventListener('keydown', wake, { once: true })
for (const box of document.querySelectorAll('.list input')) {
  box.checked = false
  box.addEventListener('change', () => { if (box.checked) ring() })
}

// The scenes. Each picture loads when the pointer comes near, and is shown once it can be painted.
const hero = document.querySelector('.hero')
const wall = document.querySelector('.wall')
const buttons = [...document.querySelectorAll('.scenes button')]
const pictures = [wall.querySelector('img')]
let wanted = 0

function picture(i) {
  if (!pictures[i]) {
    const img = pictures[i] = new Image()
    img.alt = ''
    img.src = `/img/scene-${i}.jpg`
    wall.append(img)
  }
  return pictures[i]
}

buttons.forEach((button, i) => {
  button.addEventListener('pointerenter', () => picture(i))
  button.addEventListener('focus', () => picture(i))
  button.addEventListener('click', async () => {
    wanted = i
    buttons.forEach((b, n) => b.setAttribute('aria-pressed', n === i))
    const img = picture(i)
    await img.decode().catch(() => {})
    if (wanted !== i) return
    pictures.forEach((p, n) => p?.classList.toggle('on', n === i))
    hero.style.setProperty('--tint', button.dataset.tint)
  })
})
