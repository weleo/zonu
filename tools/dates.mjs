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
const half = ['Arzt am 24.12.27 um 10 Uhr', 'Arzt am 24.12. um 10 Uhr', 'Arzt 24. Dez um 10 Uhr', 'Anruf am Mo um 10 Uhr', 'Anruf am Mo. um 10 Uhr', 'Abgabe Mo morgen', 'Morgen Zahnarzt um 9 Uhr', 'Am Montag Zahnarzt um 17 Uhr', 'Jeden Montag Yoga um 18 Uhr', 'In einer Woche Anruf um 17 Uhr', 'In einer Stunde Anruf um 17 Uhr', 'Dentist 24 Dec 2027 at 10am', 'Dentist 12/24 at 10am', 'Every week yoga at 6pm', 'Every weekday yoga at 6pm', 'Every week clean up on Monday', 'Gym Thursday next week', 'Gym Thu next week', 'Dentist 3 Jan tomorrow', 'Zahnarzt 3. Januar morgen', 'Zahnarzt am 24.12.27 morgen'].map(x => [x, ''])
// Every way to write a date that the page can't read, at every place, with a time behind it that would make it today.
const months = { en: 'January February March April May June July August September October November December Jan Feb Mar Apr Jun Jul Aug Sep Sept Oct Nov Dec', de: 'Januar Februar März April Mai Juni Juli August September Oktober November Dezember Jänner Feber Jan Feb Mär Apr Jun Jul Aug Sep Sept Okt Nov Dez' }
const forms = {
  en: [...months.en.split(' ').flatMap(m => [`3 ${m}`, `3rd ${m}`, `3 ${m} 2027`, `${m} 3`, `${m} 3rd, 2027`, `${m}. 3`, `3-${m}-27`, `the 3rd of ${m}`]), '2027-01-03', '3/1/27', '1/3', '3.1.27', '3.1.', 'Monday', 'Wed', 'next week', 'next month', 'this weekend', 'in two weeks', 'tomorrow'],
  de: [...months.de.split(' ').flatMap(m => [`3. ${m}`, `3 ${m}`, `3. ${m} 2027`, `3.${m}`, `03. ${m}.`]), '24.12.27', '24.12.2027', '24.12.', '24. 12.', '24. 12. 2027', '24.', '2027-12-24', '24/12/27', 'Montag', 'Dienstagabend', 'Mo', 'Do.'],
}
const spots = {
  en: d => [`On ${d} dentist`, `On ${d}, dentist`, `${d}: dentist`, `By ${d} call Bob`, `Dentist on ${d} with Bob`, `Dentist (${d}) with Bob`, `Dentist ${d}`, `Dentist on ${d},`].map(x => `${x} at 5pm`),
  de: d => [`Am ${d} Zahnarzt`, `Am ${d}, Zahnarzt`, `Bis ${d} Anna anrufen`, `Zahnarzt am ${d} mit Anna`, `Zahnarzt ${d}`, `Zahnarzt am ${d},`].map(x => `${x} um 17 Uhr`),
}
const spread = ['en', 'de'].flatMap(l => forms[l].flatMap(spots[l]))
spread.push(...['Nächste Woche', 'Nächsten Monat', 'Übermorgen', 'Heute', 'In drei Tagen', 'In 2 Monaten', 'Dieses Wochenende', 'Am Wochenende', 'Im Januar', 'Jeden Montag', 'Jede Woche', '24.12.27', '24.12.:', '3. Januar,', 'Montag,', 'Mo:'].map(d => `${d} Zahnarzt um 17 Uhr`))
// Words that only begin like a month or a day, and numbers that are none. They cost a to-do its date once.
const like = {
  en: 'markers apricots marbles marches mayonnaises augers juniors octopuses decorations sepals novels janitors febrifuges Mondays sundaes'.split(' ').map(w => `Buy 2 ${w}`).concat('Update to 2.0', 'Read pages 10-12', 'Pay 4.99', 'Review 3 decks', 'Split it 50/50', 'Order marmalade 2', 'Plan the trip in June', 'Write the Monday report', '2 markers for Bob'),
  de: 'Marker Aprikosen Maiskolben Junioren Augen Oktopusse Dezimeter Novellen Septette Janker Sonntagsbraten Mails'.split(' ').map(w => `2 ${w} kaufen`).concat('Kauf 2 Marker', 'Kauf 2 Aprikosen', 'Kauf 2 Maiskolben', 'Prüf 3 Mails', 'Seiten 10-12 lesen', 'Morgenessen planen', 'Bericht vom 3. Januar abgeben'),
}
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
  for (const text of spread) {
    if (!say(text).includes('| 2026-12-29')) continue
    console.error(`${lang}: "${text}" is read as today, and it has another day in it`)
    wrong++
  }
  for (const [text, want] of own[lang]) check(text, want, true)
  for (const text of like[lang]) check(`${text} ${lang === 'de' ? 'morgen' : 'tomorrow'}`, `${text} | 2026-12-30`, true)
  for (const text of ['Buy 2 markers', 'Kauf 2 Marker', 'Call Mum', 'Anna anrufen', 'Marmalade 2 jars']) check(`${text} ${lang === 'de' ? 'um 17 Uhr' : 'at 5pm'}`, `${text} | 2026-12-29 17:00`, true)
}
if (!wrong) console.log(`ok: ${read.length + alone.length + half.length + spread.length + like.en.length + like.de.length} phrases, none read wrongly in either language`)
process.exit(wrong ? 1 : 0)
