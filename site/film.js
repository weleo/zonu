// The picture under the hero is a film that hardly moves. It loads only once half of it can be seen, waits while it
// can't, plays once and then fades back to the picture. Whoever wants less motion or less data only gets the picture.
const film = document.querySelector('.film')
const video = film.querySelector('video')
const button = film.querySelector('button')
const less = matchMedia('(prefers-reduced-motion: reduce)')
let seen = false
let wanted = true

function update() {
  button.hidden = less.matches || !!navigator.connection?.saveData
  if (button.hidden) film.classList.remove('on')
  if (seen && wanted && !button.hidden) video.play().catch(() => {})
  else video.pause()
}

function name() {
  button.ariaLabel = video.paused ? 'Play the film' : 'Pause the film'
}

video.defaultPlaybackRate = video.playbackRate = .5
video.addEventListener('playing', () => film.classList.add('on'))
video.addEventListener('ended', () => {
  wanted = false
  film.classList.remove('on')
})
for (const change of ['play', 'pause', 'ended']) video.addEventListener(change, name)
button.addEventListener('click', () => {
  wanted = video.paused
  update()
})
less.addEventListener('change', update)
new IntersectionObserver(entries => {
  seen = entries.at(-1).isIntersecting
  update()
}, { threshold: .5 }).observe(film)
