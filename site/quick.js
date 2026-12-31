// Quick Add to play with: the keys open the bar, Return puts the to-do on the list. `ring`, `toggleStar` and `starred`
// come from zonu.js, and `deutsch` on the German pages from deutsch.js.
const { deutsch } = window
const stage = document.querySelector('.stage')
const keys = stage.querySelector('.keys')
const caps = keys.querySelectorAll('kbd')
const form = stage.querySelector('.add')
const field = form.querySelector('input')
const type = form.querySelector('.type')
const said = form.querySelector('.said')
const mark = form.querySelector('.mark')
const inbox = stage.querySelector('.todos')
const wait = ms => new Promise(done => setTimeout(done, ms))
const still = matchMedia('(prefers-reduced-motion: reduce)')

// ---- Dates ----

const DAYS = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday']
const SHORT = 'mon|tues?|weds?|thur?s?|fri|sat|sun'
// When a reminder for that part of the day goes off, then the first and the last hour that count as it.
const PARTS = { morning: [9, 0, 12], noon: [12, 11, 15], afternoon: [15, 12, 19], evening: [19, 16, 24], night: [19, 16, 24] }
const DAY = new RegExp(`^(?:(?:on|by) )?(?:(today|tonight|tomorrow)|(next )?(${DAYS.join('|')}))(?= |$)`)
const EVERY = new RegExp(`^every (?:(?:(other|[1-9]\\d?) )?(day|week|month|year)s?|(other )?(${DAYS.join('|')})|(morning|afternoon|evening|night))(?= |$)`)
const AHEAD = /^(?:next (week)|in (a|[1-9]\d?) (day|week)s?)(?= |$)/
const TIME = /^(?:(at|by) )?(?:(noon)|(\d\d?)(?::([0-5]\d))? ?(am|pm)?)(?= |$)/
// The date behind one of these belongs to the title: "Prepare for Monday", "Work from 9 to 5pm".
const OPEN = /(^|\s)(a|about|after|am|an|and|are|around|as|at|before|between|by|due|each|every|for|from|his|her|is|its|last|my|next|no|not|of|or|our|past|per|since|starting|than|that|the|their|this|through|till|to|until|versus|vs|was|were|when|with|without|your|[&+/=@])$/i
// Only the end was read: "Standup every weekday" and a time, "Gym in two weeks" and a day.
const HALF = new RegExp(`(^|[\\s(])(every|in|next|this),?(\\s+\\S+){0,2}\\s+(\\S*days?|weekend|(week|month|year|hour|minute)s?|morning|noon|afternoon|evening|night|${SHORT})\\W*$`, 'i')
const FEAST = new RegExp(`(^|\\s)(${DAYS.join('|')}|${SHORT}|ash|black|bloody|blue|cyber|easter|fat|freaky|good|palm|ruby|super)$`, 'i')

// What has to do with a day. Only whole words count, so that "2 markers" stay markers.
const MONTH = '(jan(uary)?|feb(ruary)?|mar(ch)?|apr(il)?|may|june?|july?|aug(ust)?|sept?(ember)?|oct(ober)?|nov(ember)?|dec(ember)?)'
const CALENDAR = new RegExp(`(^|[^a-z\u00e0-\u00ff])(${MONTH}|(${DAYS.join('|')}|day|weekday|weekend)s?|(${SHORT})|today|tonight|tomorrow|daily|(week|fortnight|month|quarter|year)(s|ly)?|every|each|next|q[1-4]|spring|summer|autumn|winter|christmas|xmas|easter|until|since|starting|in \\S+ (hour|minute)s?|the (first|second|third|\\S+th))(?![a-z\u00e0-\u00ff])|(^|[\\s(])(on|by|from|in|at|after|before|till) \\W*\\d|\\d([.,/:-]|st|nd|rd|th)|\\d ?(am|pm|uhr)(?!\\S)|(^|\\D)(19|20)\\d\\d(?!\\d)`, 'i')
// The same right before a day: "Dentist 3 Jan tomorrow".
const DATED = new RegExp(`(^|[\\s(])(\\d\\S*[ .-]*(of )?${MONTH}([.,]? \\d{4})?|${MONTH}[.,]? \\d\\S*( \\d{4})?|\\d+[./-]\\d\\S*|${DAYS.join('|')}|today|tonight|tomorrow|mid(night|day)|noon|\\d ?([ap]\\.?m|o'clock)|(at|by|@|half past) ?\\d+|(from|since|until|till|starting) (${MONTH}|\\d{4}))[.,;:!)]*$`, 'i')

// Whether the words in front of a date can stand without it.
function stands(title, found) {
  const { day, time, repeat } = found
  if (deutsch && !deutsch.stands(title, found)) return false
  if (OPEN.test(title) || HALF.test(title)) return false
  // Only a time, or a week: a day anywhere else is the one that is meant, and only the app may know it.
  if ((!day || day.days > 6 && !day.named || /^(?:every|on|by|from|in|until|since) /i.test(title)) && CALENDAR.test(title)) return false
  if (DATED.test(title)) return false
  // "Monday - Friday" and "5pm - 6pm" are spans; "Call Mum - tomorrow" isn't one.
  if (/(?:^|day|\b\d\S*)\s*[-\u2013\u2014]$/i.test(title)) return false
  if (day?.named && FEAST.test(title)) return false
  // "Buy 2 at 3"
  return !(time?.bare && !day && !repeat && /(?:^|\s)\d\S*$/.test(title))
}

// The end of a to-do, the way Zonu reads it: English, and on the German pages German first. The app knows more phrases, and
// both languages everywhere. Says where the date starts, what is left without it, and the day, the minute of that day and
// the repeat.
function understand(text, now = new Date()) {
  const words = [...text.matchAll(/\S+/g)].slice(-12)
  for (const { index } of words) {
    const rest = text.slice(index).toLowerCase().replace(/[,;!](?=\s|$)/g, '').split(/\s+/).join(' ').trim()
    const found = deutsch?.phrase(rest, now.getDay()) ?? phrase(rest, now.getDay())
    if (!found) continue
    const title = text.slice(0, index).trim()
    const when = title && stands(title.replace(/[,;!]$/, ''), found) && settle(found, now)
    return when ? { title: title.replace(/\s*[,;:\u2013\u2014-]$/, ''), from: index, ...when } : null
  }
  return null
}

// All of `rest`, or nothing. Days count from today, whose weekday is `today`.
function phrase(rest, today) {
  const f = {}
  const coming = name => (DAYS.indexOf(name) - today + 7) % 7 || 7
  while (rest) {
    let m
    if (!f.repeat && (m = EVERY.exec(rest)) && !(m[4] && f.day && f.day.days !== coming(m[4]))) {
      f.repeat = { n: m[3] || m[1] === 'other' ? 2 : Number(m[1] || 1), unit: m[2] || (m[4] ? 'week' : 'day') }
      if (m[4]) f.day = { days: coming(m[4]), named: true }
      if (!m[2]) f.part = m[5]
    } else if (!f.day && (m = AHEAD.exec(rest))) {
      f.day = { days: (m[2] ? Number(m[2]) || 1 : 1) * (m[1] || m[3] === 'week' ? 7 : 1) }
    } else if (!f.day && (m = DAY.exec(rest))) {
      // "Next Tuesday" is the one in the week after this, and a week begins on Monday.
      if (m[2]) f.day = { days: 7 - (today + 6) % 7 + (DAYS.indexOf(m[3]) + 6) % 7, named: true }
      else f.day = m[3] ? { days: coming(m[3]), named: true } : { days: m[1] === 'tomorrow' ? 1 : 0 }
      f.nextWeek = !!m[2]
      if (m[1] === 'tonight') f.part = 'night'
    } else if (f.day && !f.part && (m = /^(morning|afternoon|evening|night)(?= |$)/.exec(rest))) {
      f.part = m[1]
    } else if (!f.time && (m = TIME.exec(rest))) {
      const [, lead, noon, hour, minute, half] = m
      let h = noon ? 12 : Number(hour)
      if (half ? h < 1 || h > 12 : h > 23 || !minute && !noon && (!lead || !h)) return
      if (half) h = h % 12 + (half === 'pm' ? 12 : 0)
      f.time = {
        h, m: Number(minute || 0), half: !half && !noon && h >= 1 && h <= 12 && hour[0] !== '0', bare: !minute && !half && !noon,
        alone: half || (minute || noon ? lead : lead === 'at' && h <= 12),
      }
    } else return
    rest = rest.slice(m[0].length).trim()
  }
  if (f.time && !f.time.alone && !f.day && !f.repeat) return
  return f
}

// Turns what was read into a day and a time. Nothing when it doesn't add up or is over already.
function settle({ day, part, time, repeat, nextWeek }, now) {
  const minute = now.getHours() * 60 + now.getMinutes()
  let days = day?.days ?? 0
  // Only a week has weekdays.
  if (day?.named && repeat && repeat.unit !== 'week') return
  let at
  const [usual, first, last] = PARTS[part] ?? []
  if (time) {
    let { h } = time
    if (time.half && h < (part ? first : 7)) h += 12
    if (part && (h < first || h > last)) return
    at = h * 60 + time.m
  } else if (part) at = usual * 60
  if (at !== undefined) {
    // A series may begin today when its time is still to come.
    if (repeat && day?.named && !nextWeek && days === 7 && at > minute) days = 0
    if (!days && at <= minute) {
      if (repeat) {
        if (day) return
        days = 1
      } else if (!time) {
        at = minute - minute % 60 + 60
        if (at > (last - 1) * 60) at = undefined
      } else if ((time.bare || day) && time.half && at < 720 && !part && at + 720 > minute) at += 720
      else if (day) return
      else days = 1
    }
    if (at >= 1440) {
      days += 1
      at -= 1440
    }
  }
  return { due: new Date(now.getFullYear(), now.getMonth(), now.getDate() + days), days, at, repeat }
}

const clock = at => at === undefined ? '' : [at / 60, at % 60].map(n => String(Math.floor(n)).padStart(2, '0')).join(':')

function dayName({ days, due }) {
  if (deutsch) return deutsch.day({ days, due })
  if (days < 2) return days ? 'Tomorrow' : 'Today'
  const say = what => due.toLocaleDateString('en-US', what)
  const year = due.getFullYear() === new Date().getFullYear() ? '' : ` ${due.getFullYear()}`
  return `${say({ weekday: 'short' })}, ${due.getDate()} ${say({ month: 'short' })}${year}`
}

// ---- The bar ----

const fits = () => said.scrollWidth <= type.clientWidth

// Shows what Zonu makes of the text so far.
function read() {
  const text = field.value
  const found = understand(text)
  const date = document.createElement('b')
  if (found) date.textContent = text.slice(found.from).trimEnd()
  said.replaceChildren(found ? text.slice(0, found.from) : text, date)
  form.querySelector('.due').classList.toggle('set', !!found)
  form.querySelector('.hour').textContent = clock(found?.at)
  form.querySelector('.leaf').textContent = (found?.due ?? new Date()).getDate()
  // Longer text scrolls inside the field, out of reach, and stays in one colour.
  type.classList.toggle('two', !!found && fits())
  type.style.setProperty('--end', `${date.getBoundingClientRect().right - said.getBoundingClientRect().left}px`)
  return found
}

function open() {
  field.value = ''
  mark.ariaPressed = false
  read()
  stage.classList.add('open')
}

function close() {
  stage.classList.remove('open')
}

function add() {
  const found = read()
  const title = found?.title ?? field.value.trim()
  if (!title) return false
  const li = stage.querySelector('template').content.cloneNode(true).firstElementChild
  const when = found ? `${dayName(found)}${found.at === undefined ? '' : `, ${clock(found.at)}`}` : ''
  li.querySelector('.what').textContent = title
  li.querySelector('.when').textContent = when
  if (!found?.repeat) li.querySelector('.repeat').remove()
  const star = li.querySelector('.star')
  star.ariaPressed = mark.ariaPressed
  star.ariaLabel = starred(title)
  inbox.prepend(li)
  while (inbox.children.length > 5) inbox.lastElementChild.remove()
  const what = `${title}${when && `, ${when}`}`
  stage.querySelector('.news').textContent = deutsch?.added(what) ?? `Added ${what}`
  if (!still.matches) {
    // The new one drops in, and the others make room for it.
    const step = li.offsetHeight + 5
    const move = { duration: 170, easing: 'cubic-bezier(.2, .8, .2, 1)' }
    li.animate([{ opacity: 0, transform: `translateY(${-step / 2}px)` }, {}], move)
    for (const other of [...inbox.children].slice(1)) other.animate([{ transform: `translateY(${-step}px)` }, {}], move)
  }
  close()
  return true
}

// Once, when it comes into view, the bar shows by itself what it does, until someone takes over.
let taken = false

async function show() {
  await wait(500)
  for (const cap of caps) {
    if (taken) return
    cap.classList.add('down')
    await wait(70)
  }
  await wait(130)
  if (taken) return
  release()
  open()
  type.classList.add('ghost')
  said.textContent = field.defaultValue
  for (const letter of said.textContent) {
    await wait(letter === ' ' ? 70 : 42)
    if (taken) return
    field.value += letter
    read()
  }
  await wait(1100)
  if (taken) return
  type.classList.remove('ghost')
  add()
}

// Control, Option and W, as they are on the desk.
let held = [false, false, false]

// Lets go of the keys on the page, except for those that somebody holds.
function release() {
  caps.forEach((cap, i) => cap.classList.toggle('down', held[i]))
}

function take() {
  if (!taken) release()
  taken = true
  type.classList.remove('ghost')
}

function call() {
  take()
  if (stage.classList.contains('open') && document.activeElement === field) return leave()
  if (!stage.classList.contains('open')) open()
  field.focus({ preventScroll: true })
}

// Back to the keys, for those who came with the keyboard.
function leave() {
  close()
  keys.focus({ preventScroll: true })
}

form.addEventListener('pointerdown', take)
// Whatever else is on the bar only shows something, so a click there is one into the field.
form.addEventListener('click', event => { if (!event.target.closest('button')) field.focus({ preventScroll: true }) })
field.addEventListener('focus', take)
field.addEventListener('input', read)
form.addEventListener('keydown', event => { if (event.key === 'Escape') leave() })
mark.addEventListener('click', () => {
  toggleStar(mark)
  field.focus({ preventScroll: true })
})
form.addEventListener('submit', event => {
  event.preventDefault()
  if (add()) ring('added')
  // Not before Return is up again, or it would press the keys as well.
  if (!stage.classList.contains('open')) addEventListener('keyup', () => keys.focus({ preventScroll: true }), { once: true })
})
keys.addEventListener('click', call)

let near = false
new IntersectionObserver(([entry]) => {
  near = entry.isIntersecting
  if (near && !taken && !still.matches && !stage.dataset.shown) {
    stage.dataset.shown = true
    show()
  }
}, { threshold: .6 }).observe(stage)

// The real keys work, too, and go down on the page as they do on the desk.
function press(event) {
  const down = event.type === 'keydown'
  const w = event.code === 'KeyW'
  held = [event.ctrlKey, event.altKey, w ? down : held[2]]
  if (!near) return
  release()
  if (!down || !w || !event.ctrlKey || !event.altKey || event.repeat) return
  event.preventDefault()
  call()
}
addEventListener('keydown', press)
addEventListener('keyup', press)
addEventListener('blur', () => {
  held = [false, false, false]
  release()
})

keys.hidden = false
