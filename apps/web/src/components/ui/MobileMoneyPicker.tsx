import { useMemo, useState } from 'react'
import { Search, ChevronDown, CheckCircle2 } from 'lucide-react'
import Button from './Button'
import type { MobileMoneyOperator } from '../../data/mobileMoneyOperators'
import { useT } from '../../i18n/I18nContext'

interface MobileMoneyPickerProps {
  operators: MobileMoneyOperator[]
  operator: MobileMoneyOperator | null
  onSelectOperator: (operator: MobileMoneyOperator) => void
  phone: string
  onPhoneChange: (phone: string) => void
  phoneConfirmed: boolean
  onConfirmPhone: () => void
  phoneError?: string
}

/** Operator search + phone number capture shared by every mobile-money flow
 * (recharge, and now sending money to someone's mobile money account) —
 * pick an operator, type the number, hit "Continuer" to confirm it. */
export default function MobileMoneyPicker({
  operators,
  operator,
  onSelectOperator,
  phone,
  onPhoneChange,
  phoneConfirmed,
  onConfirmPhone,
  phoneError,
}: MobileMoneyPickerProps) {
  const t = useT()
  const [pickerOpen, setPickerOpen] = useState(false)
  const [query, setQuery] = useState('')

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase()
    if (!q) return operators
    return operators.filter((o) => o.name.toLowerCase().includes(q) || o.country.toLowerCase().includes(q))
  }, [operators, query])

  return (
    <div className="space-y-3">
      <p className="text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Opérateur')}</p>

      {operator && !pickerOpen ? (
        <button
          type="button"
          onClick={() => setPickerOpen(true)}
          className="flex w-full items-center gap-3 rounded-xl border border-slate-200 bg-white p-3 text-left"
        >
          <div className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-lg text-base ${operator.color}`}>
            {operator.flag}
          </div>
          <div className="min-w-0 flex-1">
            <p className="truncate text-sm font-medium text-slate-800">{operator.name}</p>
            <p className="truncate text-xs text-slate-400">{operator.country}</p>
          </div>
          <ChevronDown className="h-4 w-4 shrink-0 text-slate-400" />
        </button>
      ) : (
        <div className="rounded-xl border border-slate-200 bg-white">
          <div className="flex items-center gap-2 border-b border-slate-100 px-3 py-2.5">
            <Search className="h-4 w-4 shrink-0 text-slate-400" />
            <input
              autoFocus
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder={t('Rechercher un opérateur ou un pays...')}
              className="w-full text-sm outline-none placeholder:text-slate-400"
            />
          </div>
          <div className="max-h-56 overflow-y-auto">
            {filtered.length === 0 && <p className="px-3 py-4 text-center text-xs text-slate-400">{t('Aucun opérateur trouvé.')}</p>}
            {filtered.map((o) => (
              <button
                type="button"
                key={o.id}
                onClick={() => {
                  onSelectOperator(o)
                  setPickerOpen(false)
                  setQuery('')
                }}
                className="flex w-full items-center gap-3 px-3 py-2.5 text-left hover:bg-slate-50"
              >
                <div className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-lg text-sm ${o.color}`}>{o.flag}</div>
                <div className="min-w-0">
                  <p className="truncate text-sm font-medium text-slate-800">{o.name}</p>
                  <p className="truncate text-xs text-slate-400">{o.country}</p>
                </div>
              </button>
            ))}
          </div>
        </div>
      )}

      {operator && (
        <div>
          <p className="mb-1.5 text-xs font-semibold uppercase tracking-wide text-slate-500">
            {t('Numéro')} {operator.name}
          </p>
          <div className="flex gap-2">
            <input
              value={phone}
              onChange={(e) => onPhoneChange(e.target.value)}
              placeholder={`${operator.dialCode} 90 12 34 56`}
              className="w-full rounded-xl border border-slate-200 bg-white px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
            {!phoneConfirmed ? (
              <Button type="button" variant="secondary" className="shrink-0 !px-4" onClick={onConfirmPhone}>
                {t('Continuer')}
              </Button>
            ) : (
              <span className="flex shrink-0 items-center gap-1.5 rounded-xl bg-emerald-50 px-3.5 text-xs font-semibold text-emerald-700">
                <CheckCircle2 className="h-4 w-4" />
                {t('Confirmé')}
              </span>
            )}
          </div>
          {phoneError && <p className="mt-1.5 text-xs font-medium text-rose-500">{phoneError}</p>}
        </div>
      )}
    </div>
  )
}
