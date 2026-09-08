import { useState } from 'react'
import { useLocation } from 'react-router-dom'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import ConfirmPinModal from '../components/ui/ConfirmPinModal'
import CardPaymentModal from '../components/ui/CardPaymentModal'
import PaymentMethodFields from '../components/ui/PaymentMethodFields'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { usePaymentMethod } from '../hooks/usePaymentMethod'
import { PAYMENT_CATEGORY_META, type PaymentCategory } from '../data/paymentMethods'
import { formatCFA } from '../lib/format'
import { mobileMoneyOperators, type MobileMoneyOperator } from '../data/mobileMoneyOperators'

const categories: PaymentCategory[] = ['mobile_money', 'card', 'paypal', 'crypto']

function findOperatorByServiceName(name?: string): MobileMoneyOperator | undefined {
  if (!name) return undefined
  if (name.startsWith('Flooz')) return mobileMoneyOperators.find((o) => o.id === 'Togo-Flooz (Moov)')
  if (name === 'T-Money') return mobileMoneyOperators.find((o) => o.id === 'Togo-T-Money')
  if (name === 'Wave') return mobileMoneyOperators.find((o) => o.name === 'Wave')
  return undefined
}

const quickAmounts = [5000, 10000, 25000, 50000, 100000]

export default function RechargePage() {
  const location = useLocation()
  const t = useT()
  const preselected = (location.state as { service?: string } | null)?.service
  const preselectedOperator = findOperatorByServiceName(preselected)
  const recharge = useAppStore((s) => s.recharge)

  const method = usePaymentMethod({ operator: preselectedOperator })

  const [amount, setAmount] = useState('')
  const [modalOpen, setModalOpen] = useState(false)
  const [error, setError] = useState('')

  const amountNum = Number(amount.replace(/\D/g, '')) || 0

  function handleSubmit() {
    if (!method.validateMethod()) {
      setError(method.methodError)
      return
    }
    if (!amountNum) {
      setError('Entrez un montant valide.')
      return
    }
    setError('')
    setModalOpen(true)
  }

  const submitLabel =
    method.category === 'crypto' ? t("J'ai envoyé les fonds") : method.category === 'paypal' ? t('Payer avec PayPal') : t('Recharger')
  const SubmitIcon = PAYMENT_CATEGORY_META[method.category].icon

  return (
    <>
      <Topbar title="Recharge" subtitle="Rechargez votre compte via mobile money, carte, PayPal ou crypto" />
      <PageContainer>
        <Card className="mx-auto w-full max-w-lg p-6 sm:p-7">
          <PaymentMethodFields state={method} categories={categories} operators={mobileMoneyOperators} />

          <p className="mb-1.5 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Montant (FCFA)')}</p>
          <input
            value={amount}
            onChange={(e) => {
              setAmount(e.target.value.replace(/\D/g, ''))
              setError('')
            }}
            inputMode="numeric"
            placeholder="10 000"
            className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
              error ? 'border-rose-400' : 'border-slate-200'
            }`}
          />
          {error && <p className="mt-1.5 text-xs font-medium text-rose-500">{t(error)}</p>}

          <div className="mt-3 flex flex-wrap gap-2">
            {quickAmounts.map((a) => (
              <button
                key={a}
                onClick={() => {
                  setAmount(String(a))
                  setError('')
                }}
                className="rounded-full bg-slate-100 px-3.5 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-200"
              >
                {formatCFA(a)}
              </button>
            ))}
          </div>

          <Button fullWidth icon={<SubmitIcon className="h-4 w-4" />} className="mt-6" onClick={handleSubmit}>
            {submitLabel}
          </Button>
        </Card>
      </PageContainer>

      {method.category === 'card' ? (
        <CardPaymentModal
          open={modalOpen}
          onClose={() => setModalOpen(false)}
          title={t('Recharge via Carte bancaire')}
          summaryLabel={t('Montant à créditer')}
          amount={amountNum}
          confirmLabel={t('Payer')}
          onConfirm={async () => {
            const res = await recharge({ method: 'Carte bancaire', amount: amountNum })
            setAmount('')
            return res
          }}
        />
      ) : (
        <ConfirmPinModal
          open={modalOpen}
          onClose={() => setModalOpen(false)}
          title={`${t('Recharge via')} ${method.methodLabel()}`}
          summaryLabel={t('Montant à créditer')}
          amount={amountNum}
          confirmLabel={t('Confirmer la recharge')}
          onConfirm={async (pin) => {
            const res = await recharge({ method: method.methodLabel(), amount: amountNum, pin })
            setAmount('')
            return res
          }}
        />
      )}
    </>
  )
}
