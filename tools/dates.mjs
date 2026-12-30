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
const half = ['Arzt am 24.12.27 um 10 Uhr', 'Arzt am 24.12. um 10 Uhr', 'Arzt 24. Dez um 10 Uhr', 'Anruf am Mo um 10 Uhr', 'Anruf am Mo. um 10 Uhr', 'Abgabe Mo morgen', 'Morgen Zahnarzt um 9 Uhr', 'Am Montag Zahnarzt um 17 Uhr', 'Jeden Montag Yoga um 18 Uhr', 'In einer Woche Anruf um 17 Uhr', 'In einer Stunde Anruf um 17 Uhr', 'Dentist 24 Dec 2027 at 10am', 'Dentist 12/24 at 10am', 'Every week yoga at 6pm', 'Every weekday yoga at 6pm', 'Every week clean up on Monday', 'Gym Thursday next week', 'Gym Thu next week', 'Dentist 3 Jan tomorrow', 'Zahnarzt 3. Januar morgen', 'Zahnarzt am 24.12.27 morgen',
  'Kurs ab Januar um 17 Uhr', 'Kurs ab 2027 um 17 Uhr', 'Bis zum 15. Steuer abgeben um 17 Uhr', 'Jeden Werktag Yoga um 17 Uhr', 'Kurs ab Januar morgen', 'Course from January at 5pm', 'Course from 2027 at 5pm', 'By the 15th file the tax at 5pm', 'Course (3 June) tomorrow', 'Course in January next week', 'Update to 2.0 tomorrow'].map(x => [x, ''])
// Everything that has to do with a day and that the page can't read, behind every word that leads to it, at every place in a
// to-do. With only a time behind it, the page would take that for today. It has to leave all of these as they are.
const months = {
  en: 'January February March April May June July August September October November December Jan Feb Mar Apr Jun Jul Aug Sep Sept Oct Nov Dec'.split(' '),
  de: 'Januar Februar März April Mai Juni Juli August September Oktober November Dezember Jänner Feber Jan Feb Mär Apr Jun Jul Aug Sep Sept Okt Nov Dez'.split(' '),
}
const forms = {
  en: [...months.en.flatMap(m => [m, `3 ${m}`, `3rd ${m}`, `3 ${m} 2027`, `${m} 3`, `${m} 3rd, 2027`, `${m}. 3`, `3-${m}-27`, `the 3rd of ${m}`]), '2027', '2027-01-03', '3/1/27', '1/3', '3.1.27', '3.1.', 'the 3rd', 'the third', 'Monday', 'Mondays', 'Wed', 'next week', 'next month', 'this weekend', 'two weeks', '3 days', 'every weekday', 'every other Friday', 'Easter', 'spring', 'Q2', 'tomorrow'],
  de: [...months.de.flatMap(m => [m, `3. ${m}`, `3 ${m}`, `3. ${m} 2027`, `3.${m}`, `03. ${m}.`, `Ende ${m}`]), '2027', '24.12.27', '24.12.2027', '24.12.', '24. 12.', '24. 12. 2027', '24.', '15ten', 'fünfzehnten', '2027-12-24', '24/12/27', 'Montag', 'montags', 'Dienstagabend', 'Mo', 'Do.', 'So', 'nächste Woche', 'übernächste Woche', 'nächsten Monat', 'drei Tagen', '2 Monaten', 'jeden Werktag', 'jeden zweiten Dienstag', 'jede Woche', 'jeden Abend', 'alle zwei Wochen', 'täglich', 'werktags', 'Wochenende', 'Jahresende', 'Herbst', 'Ostern', 'KW 3', 'heute', 'morgen', 'übermorgen'],
}
const leads = { en: ['', 'on ', 'by ', 'from ', 'in ', 'until ', 'since ', 'starting '], de: ['', 'am ', 'ab ', 'bis ', 'bis zum ', 'seit ', 'vom ', 'im ', 'in '] }
const spots = {
  en: d => [`${d} dentist`, `${d}, dentist`, `${d}: dentist`, `Dentist ${d} with Bob`, `Dentist (${d}) with Bob`, `Dentist (${d})`],
  de: d => [`${d} Zahnarzt`, `${d}, Zahnarzt`, `${d}: Zahnarzt`, `Zahnarzt ${d} mit Anna`, `Zahnarzt (${d}) mit Anna`, `Zahnarzt (${d})`],
}
const spread = Object.fromEntries(['en', 'de'].map(l => [l, forms[l].flatMap(f => leads[l].flatMap(to => spots[l](to + f))).map(x => x[0].toUpperCase() + x.slice(1) + (l === 'de' ? ' um 17 Uhr' : ' at 5pm'))]))
// Words that only begin like a month or a day, and numbers that are none. They cost a to-do its date once.
const like = {
  en: 'markers apricots marbles marches mayonnaises augers juniors octopuses decorations sepals novels janitors febrifuges Mondays sundaes'.split(' ').map(w => `Buy 2 ${w}`).concat('Review 3 decks', 'Order marmalade 2', 'Plan the trip in June', 'Write the Monday report', '2 markers for Bob'),
  de: 'Marker Aprikosen Maiskolben Junioren Augen Oktopusse Dezimeter Novellen Septette Janker Sonntagsbraten Mails'.split(' ').map(w => `2 ${w} kaufen`).concat('Kauf 2 Marker', 'Kauf 2 Aprikosen', 'Kauf 2 Maiskolben', 'Prüf 3 Mails', 'Seiten 10-12 lesen', 'Morgenessen planen', 'Jan anrufen', 'Sommerferien planen', 'Bericht vom 3. Januar abgeben'),
}
// Where the page once read something else than the app, on the same Tuesday at 10:00: `same` is what the app
// says, and what goes to `half` has to stay as it is.
const same = [
  ['Zahnarzt diesen Dienstag um 17 Uhr', 'Zahnarzt | 2026-12-29 17:00'], ['Zahnarzt diesen Dienstagabend', 'Zahnarzt | 2026-12-29 19:00'], ['Zahnarzt diesem Dienstag', 'Zahnarzt | 2026-12-29'],
  ['Zahnarzt nächsten Dienstag um 17 Uhr', 'Zahnarzt | 2027-01-05 17:00'], ['Zahnarzt am Dienstag um 17 Uhr', 'Zahnarzt | 2027-01-05 17:00'], ['Zahnarzt diesen Mittwoch', 'Zahnarzt | 2026-12-30'],
  ['Zahnarzt um 5 am nächsten Dienstag', 'Zahnarzt | 2027-01-05 17:00'], ['Zahnarzt Dienstag 9.00 Uhr', 'Zahnarzt | 2027-01-05 09:00'],
  ['Zahnarzt nächsten Mittwoch', 'Zahnarzt | 2027-01-06'], ['Zahnarzt Dienstagabend halb 1', 'Zahnarzt | 2027-01-06 00:30'], ['Yoga jeden zweiten Dienstag', 'Yoga | 2027-01-05 | every 2 weeks'], ['Yoga jeden 2 Dienstag', 'Yoga jeden 2 | 2027-01-05'],
]
half.push(...['Zahnarzt bis 9.00 Uhr', 'Zahnarzt bis um 5', 'Yoga in zwei Monaten morgen', 'Yoga um Mitternacht morgen', 'Yoga in half an hour tomorrow', 'Yoga this evening 5pm', 'Yoga midnight tomorrow', 'Yoga half past 5 tomorrow', 'Yoga @ 5 tomorrow', 'Yoga next, week on Monday', 'Yoga every Tue tomorrow'].map(x => [x, '']))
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
  // The German page knows both.
  for (const text of lang === 'de' ? [...spread.en, ...spread.de] : spread.en) check(text, '', false)
  for (const [text, want] of own[lang]) check(text, want, true)
  if (lang === 'de') for (const [text, want] of same) check(text, want, true)
  for (const text of like[lang]) check(`${text} ${lang === 'de' ? 'morgen' : 'tomorrow'}`, `${text} | 2026-12-30`, true)
  for (const text of ['Buy 2 markers', 'Kauf 2 Marker', 'Call Mum', 'Anna anrufen', 'Marmalade 2 jars', 'Birthday party', 'Walk for 30 minutes', 'Kapitel 5 lesen', 'Wocheneinkauf machen', 'Anna am Bahnhof abholen', 'Geburtstag feiern', 'Den Garten giessen']) check(`${text} ${lang === 'de' ? 'um 17 Uhr' : 'at 5pm'}`, `${text} | 2026-12-29 17:00`, true)
}
if (!wrong) console.log(`ok: ${read.length + alone.length + half.length + same.length + spread.en.length + spread.de.length + like.en.length + like.de.length} phrases, none read wrongly in either language`)
process.exit(wrong ? 1 : 0)
