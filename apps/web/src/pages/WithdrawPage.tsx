import { useState } from 'react'
import { Download, CheckCircle2 } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import ConfirmPinModal from '../components/ui/ConfirmPinModal'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { formatCFA } from '../lib/format'

const destinations = [
  { id: 'Mobile Money', desc: 'Flooz, T-Money ou Wave' },
  { id: 'Compte bancaire', desc: 'Virement vers votre compte' },
]

export default function WithdrawPage() {
  const t = useT()
  const user = useAppStore((s) => s.user)
  const withdraw = useAppStore((s) => s.withdraw)

  const [destination, setDestination] = useState(destinations[0].id)
  const [amount, setAmount] = useState('')
  const [modalOpen, setModalOpen] = useState(false)
  const [error, setError] = useState('')

  const fee = 100
  const amountNum = Number(amount.replace(/\D/g, '')) || 0

  function handleSubmit() {
    if (!amountNum) {
      setError('Entrez un montant valide.')
      return
    }
    if (amountNum + fee > user.balance) {
      setError('Solde insuffisant pour ce retrait.')
      return
    }
    setError('')
    setModalOpen(true)
  }

  return (
    <>
      <Topbar title="Retirer des fonds" subtitle="Retirez votre solde vers mobile money ou votre banque" />
      <PageContainer>
        <Card className="mx-auto w-full max-w-lg p-6 sm:p-7">
          <p className="mb-3 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Destination')}</p>
          <div className="mb-6 space-y-2">
            {destinations.map((d) => (
              <button
                key={d.id}
                onClick={() => setDestination(d.id)}
                className={`flex w-full items-center justify-between rounded-xl border p-3.5 text-left transition-colors ${
                  destination === d.id ? 'border-brand-400 bg-brand-50/60' : 'border-slate-200 hover:bg-slate-50'
                }`}
              >
                <div>
                  <p className="text-sm font-medium text-slate-800">{t(d.id)}</p>
                  <p className="text-xs text-slate-400">{t(d.desc)}</p>
                </div>
                {destination === d.id && <CheckCircle2 className="h-4 w-4 text-brand-600" />}
              </button>
            ))}
          </div>

          <p className="mb-1.5 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Montant (FCFA)')}</p>
          <input
            value={amount}
            onChange={(e) => {
              setAmount(e.target.value.replace(/\D/g, ''))
              setError('')
            }}
            inputMode="numeric"
            placeholder="20 000"
            className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
              error ? 'border-rose-400' : 'border-slate-200'
            }`}
          />
          {error && <p className="mt-1.5 text-xs font-medium text-rose-500">{t(error)}</p>}
          <p className="mt-1.5 text-xs text-slate-400">{t('Solde disponible')} : {formatCFA(user.balance)}</p>

          <div className="mt-4 flex items-center justify-between rounded-xl bg-amber-50 px-4 py-3">
            <span className="text-sm text-amber-800">{t('Frais de retrait')}</span>
            <span className="text-sm font-semibold text-amber-800">{formatCFA(fee)}</span>
          </div>

          <Button fullWidth icon={<Download className="h-4 w-4" />} className="mt-6" onClick={handleSubmit}>
            {t('Retirer')}
          </Button>
        </Card>
      </PageContainer>

      <ConfirmPinModal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={`${t('Retrait vers')} ${t(destination)}`}
        summaryLabel={t('Montant à retirer')}
        amount={amountNum}
        confirmLabel={t('Confirmer le retrait')}
        onConfirm={async (pin) => {
          const res = await withdraw({ method: destination, amount: amountNum, pin })
          setAmount('')
          return res
        }}
      />
    </>
  )
}
