/**
 * Maps the semantic `color_key` the backend attaches to invoices/operators
 * (e.g. "rose", "indigo") to the literal Tailwind classes the UI renders.
 */
const PALETTE: Record<string, { bg: string; text: string }> = {
  brand: { bg: 'bg-brand-100', text: 'text-brand-700' },
  rose: { bg: 'bg-rose-100', text: 'text-rose-700' },
  cyan: { bg: 'bg-cyan-100', text: 'text-cyan-700' },
  indigo: { bg: 'bg-indigo-100', text: 'text-indigo-700' },
  amber: { bg: 'bg-amber-100', text: 'text-amber-700' },
  emerald: { bg: 'bg-emerald-100', text: 'text-emerald-700' },
  sky: { bg: 'bg-sky-100', text: 'text-sky-700' },
}

export function colorKeyClasses(key: string): { bg: string; text: string } {
  return PALETTE[key] ?? PALETTE.brand
}
