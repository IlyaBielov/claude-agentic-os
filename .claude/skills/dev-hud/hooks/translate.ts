import type { TicketInfo } from '../types'

// The ticket's criteria and scenarios are written in English (Jira, the planner, verify); the pane
// shows them in Ukrainian, as it does everything else. Word for word they read as calques («невидима
// рейка», «положення спокою»), so the model gets what each text is about: the ticket, and for a
// scenario its requirement and Given/When/Then. Each text is translated once; the store keeps it
// across sessions under a versioned key, so a better prompt retranslates everything once.

export const MODEL = 'sonnet'
/** Bump with the prompt or the model: older answers are dropped and asked again. */
export const VERSION = 'uk2'
const OLD_PREFIXES = ['uk:']

/** English prose worth translating: Latin words, no Cyrillic yet. */
export const needsTranslation = (text: string) => /[A-Za-z]{3,}/.test(text) && !/[Ѐ-ӿ]/.test(text)

/** title · scenario: a headline · criterion: full text · reason: a short tag · note: a plain sentence. */
export type TextKind = 'title' | 'criterion' | 'scenario' | 'reason' | 'note'
export type TextItem = { text: string; kind: TextKind }

/** Every text the card and the criteria block draw from the ticket, once each, with its kind. */
export const ticketItems = (ticket: TicketInfo | null): TextItem[] => {
  if (ticket === null) return []
  const all: TextItem[] = [{ text: ticket.title, kind: 'title' }]
  for (const a of ticket.acs ?? []) {
    all.push({ text: a.text, kind: listKind(ticket, a.text) }, { text: a.note, kind: 'note' }, { text: a.fateNote, kind: 'note' })
    for (const s of [...a.scenarios, ...(a.children ?? [])]) all.push({ text: s.name, kind: 'scenario' }, { text: s.note, kind: 'note' }, { text: s.reading ?? '', kind: 'reason' }, { text: s.why ?? '', kind: 'reason' })
  }
  for (const x of ticket.acExtras ?? []) all.push({ text: x.name, kind: 'scenario' }, { text: x.why, kind: 'reason' }, { text: x.note, kind: 'note' })
  const out: TextItem[] = []
  for (const i of all) {
    const text = i.text.trim()
    if (needsTranslation(text) && !out.some(o => o.text === text)) out.push({ ...i, text })
  }
  return out
}

// A list verify made of its own rows names scenarios, as headlines; a row of prose (a finding) keeps every fact.
const listKind = (ticket: TicketInfo, text: string): TextKind =>
  ticket.acSource !== 'verify' ? 'criterion' : text.length <= 90 ? 'scenario' : 'note'

const squash = (text: string, max: number) => {
  const one = text.replace(/\s+/g, ' ').trim()
  return one.length <= max ? one : `${one.slice(0, max - 1)}…`
}

/** What the ticket is about, for the model: its description's opening, '' when it has none. */
export const aboutOf = (ticketMd: string) => {
  const at = ticketMd.search(/^## Description\s*$/m)
  if (at === -1) return ''
  const body = ticketMd.slice(at).split('\n').slice(1)
  const end = body.findIndex(l => /^## /.test(l))
  const text = (end === -1 ? body : body.slice(0, end)).join(' ').replace(/_\(empty\)_/g, '')
  return squash(text, 700)
}

/** scenarios.md → scenario name (lower case) → `Requirement: … SHALL … · Given … · When … · Then …`. */
export const scenarioContext = (scenariosMd: string): Map<string, string> => {
  const out = new Map<string, string>()
  let req = ''
  let name = ''
  let body: string[] = []
  const flush = () => {
    if (name !== '') out.set(name.toLowerCase(), squash(`${req} · ${body.join(' ')}`, 600))
    name = ''
    body = []
  }
  for (const line of scenariosMd.split('\n')) {
    const r = /^### Requirement:\s*(.+)$/.exec(line)
    const s = /^#### Scenario:\s*(.+)$/.exec(line)
    if (r !== null || s !== null || /^#{1,3} /.test(line)) flush()
    if (r !== null) req = `Requirement: ${(r[1] ?? '').trim()}.`
    else if (s !== null) name = (s[1] ?? '').trim()
    else if (/^#{1,3} /.test(line)) req = ''
    else if (name === '' && req !== '' && /\bSHALL\b/.test(line)) req = `${req} ${squash(line, 300)}`
    else if (name !== '' && line.trim() !== '') body.push(line.replace(/^\s*-\s*/, ''))
  }
  flush()
  return out
}

// `Req · Scenario (manual narrow desktop)` → `scenario`: the way verify and the map name a scenario.
const scenarioName = (text: string) =>
  text.slice(text.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').replace(/\s*\([^)]*\)\s*$/, '').toLowerCase().trim()

/** The request body: the ticket, then each item with the context a scenario has. */
export const requestOf = (title: string, about: string, items: readonly TextItem[], scenarios: Map<string, string>) =>
  JSON.stringify({
    ticket: title,
    ...(about === '' ? {} : { about }),
    items: items.map(i => {
      const context = i.kind === 'scenario' || i.kind === 'criterion' ? scenarios.get(scenarioName(i.text)) : undefined
      return context === undefined ? { kind: i.kind, text: i.text } : { kind: i.kind, text: i.text, context }
    }),
  })

/** The store key of a text: a 32-bit FNV-1a of it; the entry keeps the text to rule out a collision. */
export const storeKey = (text: string) => {
  let h = 0x811c9dc5
  for (let i = 0; i < text.length; i++) {
    h ^= text.charCodeAt(i)
    h = Math.imul(h, 0x01000193)
  }
  return `${VERSION}:${(h >>> 0).toString(36)}`
}

/** Keys an older prompt or model left in the store. */
export const isStaleKey = (key: string) => OLD_PREFIXES.some(p => key.startsWith(p))

export const SYSTEM = `You translate a developer dashboard from English into Ukrainian. The reader is a Ukrainian front-end engineer who glances at it while working on a ticket, so each line must be understood at once: convey the meaning, never the words.

The input is a JSON object: the ticket title, what the ticket is about, and the items. Each item has a kind and an English text; a scenario item also has its context (its requirement and its Given/When/Then steps). Use the ticket and the context only to understand what a text means. Translate the text alone.

How to write:
- Literary Ukrainian under the current orthography (Український правопис 2019): right cases and agreement, the apostrophe ’, quotes «», a dash — with spaces, no Russianisms, no calques, no words left in English that have a common Ukrainian equivalent.
- Name what actually happens on the page, in plain words, in a natural Ukrainian word order (who does what). Never carry a metaphor or a jargon word over literally — find out from the context what it stands for. For example:
  "keep-list entries are never reported" → «файли зі списку винятків ніколи не потрапляють у звіт»;
  "the card rides up with the content" → «картка їде вгору разом зі сторінкою»;
  "the sticky header never covers the first row" → «закріплений хедер не перекриває першого рядка»;
  "debounced input fires once" → «поле надсилає запит один раз, коли користувач перестав друкувати»;
  "jitter" → «дрібні коливання»; "guard" → «захист» or «перевірка»; "fallback" → «запасний варіант»; "happy path" → «звичайний сценарій».
- Scenario names are often coined by the planner: "ghost", "rail", "flip", "anchor", "rest", "carry". Do not translate such a word; read the scenario's Then step in its context and name what is observed there — what the user sees, or what the code does. A test: would a colleague who never saw the English understand the line? If not, rewrite it. For example, a scenario "The ghost row never steals focus" whose Then says Tab skips the hidden placeholder row → «Tab пропускає прихований рядок-заповнювач», never «рядок-привид не краде фокус».
- Use the words Ukrainian front-end developers use: десктоп, мобільна версія, вікно браузера (for viewport), прокрутка, сторінка, лендинг, картка, кнопка, хедер, футер, модальне вікно, поле, фільтр, тест, спек, фікстура, рев’ю, бекенд, сервер, дифф.
  The dashboard's own phases: plan gate → гейт плану, implement gate → гейт реалізації, verify → перевірка, review → рев’ю, research → дослідження, decision → рішення, step → крок, round → раунд, fix round → раунд виправлень.
- Keep exactly as written: code identifiers, file names and paths, URLs and routes, CSS classes, selectors and properties, commands and flags, API fields and values, error codes, numbers with units, dates, ticket keys, and the app's English UI labels quoted in the text — keep such a label in English inside «».
- The kind decides the form:
  title, scenario — a short headline (aim for at most 60 characters), present tense, no full stop;
  criterion — one or two complete sentences, every condition and number kept;
  reason — a terse tag (aim for at most 35 characters): "implement gate 2026-10-08" → «гейт реалізації, 08.10», "Decision 1 (carry)" → «рішення 1, перенесене», "cleanup / zone hygiene" → «прибирання слухачів»;
  note — plain sentences, every fact kept (numbers, routes, names).
- Before answering, reread every line as a Ukrainian colleague would: fix grammar, gender and case agreement, and anything that sounds translated.

Answer with a JSON array of strings only: one per item, in the same order.`

/** The model's answer → one translation per input, or null when it is not that. */
export const parseReply = (reply: string, count: number): string[] | null => {
  const from = reply.indexOf('[')
  const to = reply.lastIndexOf(']')
  if (from === -1 || to <= from) return null
  try {
    const list: unknown = JSON.parse(reply.slice(from, to + 1))
    if (!Array.isArray(list) || list.length !== count || !list.every(t => typeof t === 'string' && t.trim() !== '')) return null
    return list.map(t => (t as string).trim())
  } catch {
    return null
  }
}

/** At most `size` items and about `chars` characters per request: one reply stays well under its cap. */
export const batches = <T extends { text: string }>(items: readonly T[], size = 25, chars = 6000): T[][] => {
  const out: T[][] = []
  let cur: T[] = []
  let len = 0
  for (const t of items) {
    if (cur.length > 0 && (cur.length >= size || len + t.text.length > chars)) {
      out.push(cur)
      cur = []
      len = 0
    }
    cur.push(t)
    len += t.text.length
  }
  if (cur.length > 0) out.push(cur)
  return out
}
