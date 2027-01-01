// Whether the date reader of the website ever reads a phrase of the app's own tests differently than the app does:
// node tools/dates.mjs. It may leave alone what it doesn't know, but a wrong date is worse than none.
// site/rehearse.sh runs it.
import { readFileSync } from 'node:fs'
const quick = readFileSync('site/quick.js', 'utf8')
const reader = quick.slice(quick.indexOf('// ---- Dates ----'), quick.indexOf('const clock ='))
const understand = new Function(`${reader}; return understand`)()
const now = new Date(2026, 11, 29, 10, 0)
const two = n => String(n).padStart(2, 0)
const tests = readFileSync('core/quick_tests.blood', 'utf8')
const read = [...tests.matchAll(/^\s+\("(.*?)", "(.*? \| .*?)"\)/gm)].map(m => [m[1], m[2]])
const alone = [...tests.matchAll(/untouched\(\[([\s\S]*?)\]\)/g)].flatMap(m => [...m[1].matchAll(/"(.*?)"/g)].map(x => x[1]))
// Dates that only the app reads, with a day or time behind them that the page would take for all there is.
const half = [
  'Dentist 24 Dec 2027 at 10am', 'Dentist 12/24 at 10am', 'Every week yoga at 6pm', 'Every weekday yoga at 6pm',
  'Every week clean up on Monday', 'Gym Thursday next week', 'Gym Thu next week', 'Dentist 3 Jan tomorrow',
  'Course from January at 5pm', 'Course from 2027 at 5pm', 'By the 15th file the tax at 5pm',
  'Course (3 June) tomorrow', 'Course in January next week', 'Update to 2.0 tomorrow', 'Yoga in half an hour tomorrow',
  'Yoga this evening 5pm', 'Yoga midnight tomorrow', 'Yoga half past 5 tomorrow', 'Yoga @ 5 tomorrow',
  'Yoga next, week on Monday', 'Yoga every Tue tomorrow',
]
// Everything that has to do with a day and that the page can't read, behind every word that leads to it, at every place in a
// to-do. With only a time behind it, the page would take that for today. It has to leave all of these as they are.
const months = 'January February March April May June July August September October November December Jan Feb Mar Apr Jun Jul Aug Sep Sept Oct Nov Dec'.split(' ')
const forms = [...months.flatMap(m => [m, `3 ${m}`, `3rd ${m}`, `3 ${m} 2027`, `${m} 3`, `${m} 3rd, 2027`, `${m}. 3`, `3-${m}-27`, `the 3rd of ${m}`]), '2027', '2027-01-03', '3/1/27', '1/3', '3.1.27', '3.1.', 'the 3rd', 'the third', 'Monday', 'Mondays', 'Wed', 'next week', 'next month', 'this weekend', 'two weeks', '3 days', 'every weekday', 'every other Friday', 'Easter', 'spring', 'Q2', 'tomorrow']
const leads = ['', 'on ', 'by ', 'from ', 'in ', 'until ', 'since ', 'starting ']
const spots = d => [`${d} dentist`, `${d}, dentist`, `${d}: dentist`, `Dentist ${d} with Bob`, `Dentist (${d}) with Bob`, `Dentist (${d})`]
const spread = forms.flatMap(f => leads.flatMap(to => spots(to + f))).map(x => `${x[0].toUpperCase()}${x.slice(1)} at 5pm`)
// Words that only begin like a month or a day, and numbers that are none. They cost a to-do its date once.
const like = 'markers apricots marbles marches mayonnaises augers juniors octopuses decorations sepals novels janitors febrifuges Mondays sundaes'.split(' ').map(w => `Buy 2 ${w}`).concat('Review 3 decks', 'Order marmalade 2', 'Plan the trip in June', 'Write the Monday report', '2 markers for Bob')
// What the page itself says. This has to be read.
const own = [['Buy bread tomorrow', 'Buy bread | 2026-12-30'], ['Book the dentist tomorrow', 'Book the dentist | 2026-12-30'], ['Clean the windows every 2 weeks', 'Clean the windows | 2026-12-29 | every 2 weeks']]

const say = text => {
  const r = understand(text, now)
  if (!r) return ''
  const day = `${r.due.getFullYear()}-${two(r.due.getMonth() + 1)}-${two(r.due.getDate())}`
  const at = r.at === undefined ? '' : ` ${two(Math.floor(r.at / 60))}:${two(r.at % 60)}`
  const again = r.repeat ? ` | every ${r.repeat.n > 1 ? `${r.repeat.n} ${r.repeat.unit}s` : r.repeat.unit}` : ''
  return `${r.title} | ${day}${at}${again}`
}
let wrong = 0
const check = (text, want, due) => {
  const has = say(text)
  if (has === want || !has && !due) return
  console.error(`"${text}" is read as "${has}", and not as "${want}"`)
  wrong++
}
if (read.length < 100 || alone.length < 30) { console.error('core/quick_tests.blood has its phrases in another form now'); wrong++ }
for (const [text, want] of read) check(text, want, false)
for (const text of [...alone, ...half, ...spread]) check(text, '', false)
for (const [text, want] of own) check(text, want, true)
for (const text of like) check(`${text} tomorrow`, `${text} | 2026-12-30`, true)
const plain = ['Buy 2 markers', 'Call Mum', 'Marmalade 2 jars', 'Birthday party', 'Walk for 30 minutes']
for (const text of plain) check(`${text} at 5pm`, `${text} | 2026-12-29 17:00`, true)
if (!wrong) console.log(`ok: ${read.length + alone.length + half.length + spread.length + own.length + like.length + plain.length} phrases, none read wrongly`)
process.exit(wrong ? 1 : 0)
