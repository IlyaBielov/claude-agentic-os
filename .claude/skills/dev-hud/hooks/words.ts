// The pane speaks Ukrainian, as every report of the Agentic OS does: names of things
// (files, commands, branches, tsc / lint / e2e) stay as they are, the words around them do not.

/** 1 файл · 2 файли · 5 файлів: the count with the noun form Ukrainian takes after it. */
export const uk = (n: number, one: string, few: string, many: string) => {
  const d = Math.abs(n) % 10
  const h = Math.abs(n) % 100
  return `${n} ${d === 1 && h !== 11 ? one : d >= 2 && d <= 4 && (h < 12 || h > 14) ? few : many}`
}

// The runs' stage codes (activity.ts keeps them in English: the logic matches on them).
const STAGE: Record<string, string> = {
  building: 'збирається',
  'starting Vitest': 'запускає Vitest',
  'running specs': 'йдуть тести',
  starting: 'стартує',
  running: 'йде',
  'signing in': 'логіниться',
  'waiting for the e2e lock': 'чекає черги e2e',
}

export const stageWord = (stage: string) => STAGE[stage] ?? stage
