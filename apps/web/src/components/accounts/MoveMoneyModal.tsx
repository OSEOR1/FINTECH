import { useState } from 'react'
import { ArrowRight } from 'lucide-react'
import Modal from '../ui/Modal'
import Button from '../ui/Button'
import { formatCFA } from '../../lib/format'
import { isApiError } from '../../auth/AuthContext'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'

interface MoveMoneyModalProps {
  open: boolean
  onClose: () => void
  title: string
  fromAccountId: string
  toAccountId: string
  fromLabel: string
  toLabel: string
  /** Balance available on the source account. */
  available: number
}

/** Moves money between two of the user's own pockets. No PIN and no fee:
 * nothing leaves the user, so there is nothing to authorise or charge.
 * Mirrors the mobile app's move sheet. */
export default function MoveMoneyModal({
  open,
  onClose,
  title,
  fromAccountId,
  toAccountId,
  fromLabel,
  toLabel,
  available,
}: MoveMoneyModalProps) {
  const t = useT()
  const moveBetweenAccounts = useAppStore((s) => s.moveBetweenAccounts)
  const [amount, setAmount] = useState('')
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  const amountNum = Number(amount.replace(/\D/g, '')) || 0

  function handleClose() {
    setAmount('')
    setError('')
    setSubmitting(false)
    onClose()
  }

  async function handleSubmit() {
    if (submitting) return
    if (!amountNum) {
      setError('Entrez un montant valide.')
      return
    }
    if (amountNum > available) {
      setError(`Solde insuffisant sur « ${fromLabel} ».`)
      return
    }
    setError('')
    setSubmitting(true)
    try {
      await moveBetweenAccounts({ fromAccountId, toAccountId, amount: amountNum })
      handleClose()
    } catch (err) {
      setError(isApiError(err) ? err.message : 'Virement impossible pour le moment.')
      setSubmitting(false)
    }
  }

  return (
    <Modal open={open} onClose={handleClose} title={title}>
      <div>
        <div className="mb-4 flex items-center gap-2 rounded-xl bg-slate-50 px-3.5 py-3 text-sm">
          <span className="min-w-0 flex-1 truncate font-medium text-slate-700">{fromLabel}</span>
          <ArrowRight className="h-4 w-4 shrink-0 text-slate-400" />
          <span className="min-w-0 flex-1 truncate text-right font-medium text-slate-700">{toLabel}</span>
        </div>

        <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Montant')}</label>
        <div className="relative">
          <input
            value={amount}
            onChange={(e) => {
              setAmount(e.target.value.replace(/\D/g, ''))
              setError('')
            }}
            inputMode="numeric"
            autoFocus
            placeholder="10 000"
            className={`w-full rounded-xl border px-3.5 py-2.5 pr-16 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
              error ? 'border-rose-400' : 'border-slate-200'
            }`}
          />
          <span className="pointer-events-none absolute right-3.5 top-1/2 -translate-y-1/2 text-xs font-medium text-slate-400">
            FCFA
          </span>
        </div>
        <p className="mt-1.5 text-xs text-slate-400">
          {t('Disponible')} : {formatCFA(available)}
        </p>
        {error && <p className="mt-2 text-xs font-medium text-rose-500">{t(error)}</p>}

        <Button fullWidth className="mt-5" onClick={handleSubmit} disabled={submitting || !amountNum}>
          {submitting ? t('Un instant...') : t('Transférer')}
        </Button>
      </div>
    </Modal>
  )
}
