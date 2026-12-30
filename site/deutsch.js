// What zonu.js and quick.js say and understand on the German pages, which load this first. The date at the end of a to-do
// is read as core/quick.blood does it. The app knows more phrases.
window.deutsch = (() => {
  const TAGE = ['sonntag', 'montag', 'dienstag', 'mittwoch', 'donnerstag', 'freitag', 'samstag']
  const ZAHLEN = ['ein', 'zwei', 'drei', 'vier', 'fünf', 'sechs', 'sieben', 'acht', 'neun', 'zehn', 'elf', 'zwölf']
  const TEILE = { morgen: 'morning', früh: 'morning', vormittag: 'morning', mittag: 'noon', nachmittag: 'afternoon', abend: 'evening' }
  const EINHEITEN = { tag: 'day', woche: 'week', monat: 'month', jahr: 'year' }
  const tage = TAGE.join('|'), teile = Object.keys(TEILE).join('|'), zahl = `${ZAHLEN.join('|')}|[1-9]\\d?`
  const naechst = '(?:nächste|kommende)[nrs]?'
  const TAG = new RegExp(`^(?:(?:bis )?(?:(heute)|(morgen)|(übermorgen))|(?:(?:am|bis|diesen) )?(${naechst} )?(${tage})(${teile})?)(?= |$)`)
  const VORAUS = new RegExp(`^(?:${naechst} woche(?: (?:am )?(${tage}))?|in (eine[mr]|${zahl}) (tag|woche)(?:e?n)?)(?= |$)`)
  const JEDE = new RegExp(`^(?:jede[ns]?|alle) (?:(zweite[ns]?|${zahl}) )?(?:(tag|woche|monat|jahr)e?n?|(${tage})(${teile})?|(${teile}))(?= |$)`)
  const TEIL = new RegExp(`^(${teile})(?= |$)`)
  const TEILS = new RegExp(`^(${teile})s(?= |$)`)
  const ZEIT = new RegExp(`^(?:(um|bis(?: um)?) )?(?:halb (${zahl})|(\\d\\d?)(?:([:.])([0-5]\\d))?( ?uhr(?: ([0-5]\\d))?)?)(?= |$)`)
  // The date behind one of these belongs to the title: "Vorbereiten für Montag", "Laufen am Morgen".
  const OFFEN = /(?:^|\s)(?:ab|alle|als|am|bis|das|de[mnrs]|die|diese[nr]|eine?|eine[mnr]|für|gegen|guten?|ist|jede[nrs]?|letzte[nrs]?|meine?|mit|nicht|oder|ohne|seit|um|und|vo[mnr]|war|zu[mr])$/i
  // "Training jeden Werktag" and then a time: half of it would be worse than nothing.
  const HALB = /(?:^|\s)(?:jede[nrs]?|alle)(?: \S+){0,2} (?:\S*tage?|mittwoch|wochen?|wochenende|monate?|jahre?|stunden?|minuten?|morgen|abend)$/i
  const SPANNE = new RegExp(`(?:^|${tage}|\\d\\S*)\\s*[-\u2013\u2014]$`, 'i')
  // A date that only the app can read, and then something this page can: "Zahnarzt am 24.12.27 um 9", "Anruf am Mo um 10".
  const DATUM = /(?:\d\.\s?(?:\d*\.?\d*|(?:jan|feb|mär|apr|jun|jul|aug|sept?|okt|nov|dez)\.?)|\d[-\/]\d+|\d{4}|januar|februar|märz|april|mai|juni|juli|august|september|oktober|november|dezember|in \S+ (?:tag|woche|monat|jahr)(?:e?n)?)$/i
  const WOCHENTAG = new RegExp(`(?:^|[\\s-])(?:${tage}|mo|di|mi|do|fr|sa|so)\\.?$`, 'i')
  const zahlen = wort => ZAHLEN.indexOf(wort) + 1 || Number(wort)

  return {
    today: 'Heute',
    done: 'Alles erledigt!',
    quiet: 'Hak das hier ab',
    star: title => `${title}: Stern`,
    added: what => `Hinzugefügt: ${what}`,
    day({ days, due }) {
      if (days < 2) return days ? 'Morgen' : 'Heute'
      const year = due.getFullYear() === new Date().getFullYear() ? undefined : 'numeric'
      return due.toLocaleDateString('de-CH', { weekday: 'short', day: 'numeric', month: 'short', year })
    },
    stands(title) {
      if (OFFEN.test(title) || HALB.test(title) || SPANNE.test(title)) return false
      // "Morgen Zahnarzt um 9 Uhr" has its day in front, which only the app can read.
      if ([TAG, VORAUS, JEDE, /^in \S+ (?:minute|stunde|monat|jahr)/].some(day => day.test(title.toLowerCase()))) return false
      return !WOCHENTAG.test(title) && !DATUM.test(title)
    },
    // The same as `phrase` in quick.js.
    phrase(rest, today) {
      const f = {}
      const coming = name => (TAGE.indexOf(name) - today + 7) % 7 || 7
      // The one in the week after this, and a week begins on Monday.
      const next = name => 7 - (today + 6) % 7 + (TAGE.indexOf(name) + 6) % 7
      while (rest) {
        let m
        if (!f.repeat && (m = JEDE.exec(rest)) && !(m[3] && f.day && f.day.days !== coming(m[3])) && !(m[1] && m[5])) {
          f.repeat = { n: m[1] ? m[1].startsWith('zweite') ? 2 : zahlen(m[1]) : 1, unit: EINHEITEN[m[2]] ?? (m[3] ? 'week' : 'day') }
          if (m[3]) f.day = { days: coming(m[3]), named: true }
          if (m[4] || m[5]) f.part = TEILE[m[4] || m[5]]
        } else if (!f.day && (m = VORAUS.exec(rest))) {
          if (m[1]) f.day = { days: next(m[1]), named: true }
          else f.day = { days: m[2] ? (zahlen(m[2]) || 1) * (m[3] === 'tag' ? 1 : 7) : 7 }
        } else if (!f.day && (m = TAG.exec(rest))) {
          f.day = m[5] ? { days: m[4] ? next(m[5]) : coming(m[5]), named: true } : { days: m[1] ? 0 : m[2] ? 1 : 2 }
          if (m[6]) f.part = TEILE[m[6]]
        } else if (!f.part && (m = (f.day && TEIL.exec(rest)) || (f.time && TEILS.exec(rest)))) {
          f.part = TEILE[m[1]]
        } else if (!f.time && (m = ZEIT.exec(rest))) {
          const [, lead, half, hour, mark, minute, uhr, more] = m
          const at = lead?.endsWith('um')
          const bare = !half && !minute && !uhr
          let h = half ? zahlen(half) : Number(hour)
          // "5.30" may be a price.
          if (half ? h > 12 : h > 23 || mark === '.' && !uhr || minute && more || bare && (!lead || !h)) return
          if (half) h = h - 1 || 12
          f.time = { h, m: half ? 30 : Number(minute || more || 0), half: h >= 1 && h <= 12 && hour?.[0] !== '0', bare, alone: uhr || (bare ? at : lead) }
        } else return
        rest = rest.slice(m[0].length).trim()
      }
      if (f.time && !f.time.alone && !f.day && !f.repeat) return
      return f
    },
  }
})()
