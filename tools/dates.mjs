// Whether the date reader of the website, in both languages, ever reads a phrase of the app's own tests differently than the
// app does: node tools/dates.mjs. It may leave alone what it doesn't know, but a wrong date is worse than none.
// site/rehearse.sh runs it.
import { readFileSync } from 'node:fs'
const quick = readFileSync('site/quick.js', 'utf8')
const reader = quick.slice(quick.indexOf('// ---- Dates ----'), quick.indexOf('const clock ='))
const now = new Date(2026, 11, 29, 10, 0)
const two = n => String(n).padStart(2, 0)
const tests = readFileSync('core/quick_tests.blood', 'utf8')
const read = [...tests.matchAll(/^\s+\("(.*?)", "(.*? \| .*?)"\)/gm)].map(m => [m[1], m[2]])
const alone = [...tests.matchAll(/untouched\(\[([\s\S]*?)\]\)/g)].flatMap(m => [...m[1].matchAll(/"(.*?)"/g)].map(x => [x[1], '']))
// Dates that only the app reads, with a time behind them that the page would take for all there is.
const half = ['Arzt am 24.12.27 um 10 Uhr', 'Arzt am 24.12. um 10 Uhr', 'Arzt 24. Dez um 10 Uhr', 'Anruf am Mo um 10 Uhr', 'Anruf am Mo. um 10 Uhr', 'Abgabe Mo morgen', 'Morgen Zahnarzt um 9 Uhr', 'Am Montag Zahnarzt um 17 Uhr', 'Jeden Montag Yoga um 18 Uhr', 'In einer Woche Anruf um 17 Uhr', 'In einer Stunde Anruf um 17 Uhr', 'Dentist 24 Dec 2027 at 10am', 'Dentist 12/24 at 10am'].map(x => [x, ''])
// What the pages themselves say. This has to be read.
const own = {
  en: [['Buy bread tomorrow', 'Buy bread | 2026-12-30'], ['Book the dentist tomorrow', 'Book the dentist | 2026-12-30'], ['Clean the windows every 2 weeks', 'Clean the windows | 2026-12-29 | every 2 weeks']],
  de: [['Brot kaufen morgen', 'Brot kaufen | 2026-12-30'], ['Zahnarzt morgen um 10 Uhr', 'Zahnarzt | 2026-12-30 10:00'], ['Fenster putzen alle 2 Wochen', 'Fenster putzen | 2026-12-29 | every 2 weeks']],
}
let wrong = 0
if (read.length < 100 || alone.length < 30) { console.error('core/quick_tests.blood has its phrases in another form now'); wrong++ }
for (const lang of ['en', 'de']) {
  const window = {}
  if (lang === 'de') new Function('window', readFileSync('site/deutsch.js', 'utf8'))(window)
  const understand = new Function('deutsch', `${reader}; return understand`)(window.deutsch)
  const say = text => {
    const r = understand(text, now)
    if (!r) return ''
    const day = `${r.due.getFullYear()}-${two(r.due.getMonth() + 1)}-${two(r.due.getDate())}`
    const at = r.at === undefined ? '' : ` ${two(Math.floor(r.at / 60))}:${two(r.at % 60)}`
    const again = r.repeat ? ` | every ${r.repeat.n > 1 ? `${r.repeat.n} ${r.repeat.unit}s` : r.repeat.unit}` : ''
    return `${r.title} | ${day}${at}${again}`
  }
  const check = (text, want, due) => {
    const has = say(text)
    if (has === want || !has && !due) return
    console.error(`${lang}: "${text}" is read as "${has}", and not as "${want}"`)
    wrong++
  }
  for (const [text, want] of [...read, ...alone, ...half]) check(text, want, false)
  for (const [text, want] of own[lang]) check(text, want, true)
}
if (!wrong) console.log(`ok: ${read.length + alone.length + half.length} phrases, none read wrongly in either language`)
process.exit(wrong ? 1 : 0)
