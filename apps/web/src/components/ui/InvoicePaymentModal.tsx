import { useEffect, useState } from 'react'
import { AlertTriangle } from 'lucide-react'
import Modal from './Modal'
import Button from './Button'
import ConfirmPinModal from './ConfirmPinModal'
import CardPaymentModal from './CardPaymentModal'
import PaymentMethodFields from './PaymentMethodFields'
import { usePaymentMethod } from '../../hooks/usePaymentMethod'
import { mobileMoneyOperators } from '../../data/mobileMoneyOperators'
import type { PaymentCategory } from '../../data/paymentMethods'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'
import { formatCFA } from '../../lib/format'
import type { Invoice } from '../../types'

const categories: PaymentCategory[] = ['wallet', 'mobile_money', 'card', 'paypal', 'crypto']

interface InvoicePaymentModalProps {
  open: boolean
  onClose: () => void
  invoice: Invoice | null
}

/** Paying a bill used to only ever mean "debit the wallet balance after a
 * PIN" — with no way to actually choose how you pay, and a dead end if that
 * balance was too low. This lets the method be picked directly, exactly
 * like Recharge: from the wallet balance (unchanged default), or straight
 * through mobile money, a card, PayPal or crypto — none of which touch the
 * balance at all. */
export default function InvoicePaymentModal({ open, onClose, invoice }: InvoicePaymentModalProps) {
  const t = useT()
  const user = useAppStore((s) => s.user)
  const payInvoice = useAppStore((s) => s.payInvoice)
  const method = usePaymentMethod({ category: 'wallet' })
  const [phase, setPhase] = useState<'method' | 'final'>('method')
  const [error, setError] = useState('')

  const insufficientBalance = invoice ? user.balance < invoice.amount : false

  // The wallet-insufficient error is specific to the "wallet" method — stale
  // once the user switches to any other one, so it shouldn't linger.
  useEffect(() => {
    setError('')
  }, [method.category])

  function handleClose() {
    setPhase('method')
    setError('')
    onClose()
  }

  function handleContinue() {
    if (method.category === 'wallet') {
      if (insufficientBalance) {
        setError('Solde insuffisant. Choisissez une autre méthode de paiement ci-dessus.')
        return
      }
    } else if (method.category !== 'card' && !method.validateMethod()) {
      setError(method.methodError)
      return
    }
    setError('')
    setPhase('final')
  }

  if (!invoice) return null

  return (
    <>
      <Modal open={open && phase === 'method'} onClose={handleClose} title="Payer la facture" maxWidth="max-w-md">
        <div className="mb-4 rounded-xl bg-slate-50 p-4">
          <div className="flex items-center justify-between text-sm">
            <span className="text-slate-500">{invoice.label}</span>
            <span className="font-semibold text-slate-900">{formatCFA(invoice.amount)}</span>
          </div>
        </div>

        <PaymentMethodFields
          state={method}
          categories={categories}
          operators={mobileMoneyOperators}
          walletSlot={
            <div
              className={`mb-6 rounded-xl p-4 text-sm ${
                insufficientBalance ? 'bg-rose-50 text-rose-700' : 'bg-slate-50 text-slate-600'
              }`}
            >
              <div className="flex items-center justify-between">
                <span>{t('Solde disponible')}</span>
                <span className="font-semibold">{formatCFA(user.balance)}</span>
              </div>
              {insufficientBalance && (
                <p className="mt-2 flex items-center gap-1.5 text-xs font-medium">
                  <AlertTriangle className="h-3.5 w-3.5 shrink-0" />
                  {t('Solde insuffisant pour cette facture — choisissez une autre méthode ci-dessus.')}
                </p>
              )}
            </div>
          }
        />

        {error && <p className="mb-3 text-xs font-medium text-rose-500">{t(error)}</p>}
        <Button fullWidth onClick={handleContinue}>
          {t('Continuer')}
        </Button>
      </Modal>

      {method.category === 'card' ? (
        <CardPaymentModal
          open={open && phase === 'final'}
          onClose={handleClose}
          title={`${t('Payer')} — ${invoice.label}`}
          summaryLabel={t('Montant de la facture')}
          amount={invoice.amount}
          confirmLabel={t('Payer')}
          onConfirm={() => payInvoice(invoice.id, 'Carte bancaire')}
        />
      ) : (
        <ConfirmPinModal
          open={open && phase === 'final'}
          onClose={handleClose}
          title={`${t('Payer')} — ${invoice.label}`}
          summaryLabel={`${t('Montant')} · ${method.methodLabel()}`}
          amount={invoice.amount}
          confirmLabel={t('Payer la facture')}
          onConfirm={(pin) => payInvoice(invoice.id, method.methodLabel(), pin)}
        />
      )}
    </>
  )
}
