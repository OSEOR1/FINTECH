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

export function formatDateLong(date: Date = new Date()): string {
  const formatted = new Intl.DateTimeFormat('fr-FR', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(date)
  return formatted.charAt(0).toUpperCase() + formatted.slice(1)
}

export function formatCompact(value: number): string {
  if (value >= 1_000_000) return `${(value / 1_000_000).toFixed(1).replace('.', ',')}M`
  if (value >= 1_000) return `${(value / 1_000).toFixed(1).replace('.', ',')}K`
  return formatAmount(value)
}
