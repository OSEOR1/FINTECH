import type { ReactNode } from 'react'
import type { TransactionStatus } from '../../types'
import { useT } from '../../i18n/I18nContext'

const statusStyles: Record<TransactionStatus, string> = {
  Validé: 'bg-emerald-50 text-emerald-700',
  'En cours': 'bg-amber-50 text-amber-700',
  Suspect: 'bg-rose-50 text-rose-700',
  Payé: 'bg-emerald-50 text-emerald-700',
  Échoué: 'bg-rose-50 text-rose-700',
}

export function StatusBadge({ status }: { status: TransactionStatus }) {
  const t = useT()
  return (
    <span className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium ${statusStyles[status]}`}>
      {t(status)}
    </span>
  )
}

export function CountBadge({ count }: { count: number }) {
  if (count <= 0) return null
  return (
    <span className="ml-auto flex h-5 min-w-5 items-center justify-center rounded-full bg-rose-500 px-1 text-[11px] font-semibold text-white">
      {count}
    </span>
  )
}

export function Pill({ children, tone = 'slate' }: { children: ReactNode; tone?: 'slate' | 'brand' | 'emerald' | 'amber' }) {
  const tones: Record<string, string> = {
    slate: 'bg-slate-100 text-slate-600',
    brand: 'bg-brand-50 text-brand-700',
    emerald: 'bg-emerald-50 text-emerald-700',
    amber: 'bg-amber-50 text-amber-700',
  }
  return <span className={`inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs font-medium ${tones[tone]}`}>{children}</span>
}
