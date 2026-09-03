export function formatAmount(value: number): string {
  return new Intl.NumberFormat('fr-FR').format(Math.round(Math.abs(value)))
}

export function formatSigned(value: number): string {
  const sign = value >= 0 ? '+' : '-'
  return `${sign}${formatAmount(value)}`
}

export function formatCFA(value: number): string {
  return `${formatAmount(value)} FCFA`
}

export function formatDateLong(date: Date = new Date(), locale: 'fr' | 'en' = 'fr'): string {
  const formatted = new Intl.DateTimeFormat(locale === 'en' ? 'en-US' : 'fr-FR', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(date)
  return formatted.charAt(0).toUpperCase() + formatted.slice(1)
}

/** "12 septembre 2026" — used for user-entered due dates (invoices), where a
 * relative countdown wouldn't make sense. */
export function formatDateShort(date: Date): string {
  return new Intl.DateTimeFormat('fr-FR', { day: 'numeric', month: 'long', year: 'numeric' }).format(date)
}

export function formatCompact(value: number): string {
  if (value >= 1_000_000) return `${(value / 1_000_000).toFixed(1).replace('.', ',')}M`
  if (value >= 1_000) return `${(value / 1_000).toFixed(1).replace('.', ',')}K`
  return formatAmount(value)
}
