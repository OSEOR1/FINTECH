import { useState } from 'react'
import { useLocation } from 'react-router-dom'
import { CreditCard, CheckCircle2 } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import ConfirmPinModal from '../components/ui/ConfirmPinModal'
import CardPaymentModal from '../components/ui/CardPaymentModal'
import { useAppStore } from '../store/useAppStore'
import { formatCFA } from '../lib/format'

const methods = [
  { id: 'Flooz Moov', color: 'bg-amber-100', textColor: 'text-amber-700', code: 'FLOOZ' },
  { id: 'T-Money', color: 'bg-sky-100', textColor: 'text-sky-700', code: 'T-MNY' },
  { id: 'Wave', color: 'bg-emerald-100', textColor: 'text-emerald-700', code: 'WAVE' },
  { id: 'Carte bancaire', color: 'bg-indigo-100', textColor: 'text-indigo-700', code: 'CARD' },
]

const quickAmounts = [5000, 10000, 25000, 50000, 100000]

export default function RechargePage() {
  const location = useLocation()
  const preselected = (location.state as { service?: string } | null)?.service
  const recharge = useAppStore((s) => s.recharge)

  const [method, setMethod] = useState(methods.find((m) => preselected?.includes(m.id))?.id ?? methods[0].id)
  const [amount, setAmount] = useState('')
  const [modalOpen, setModalOpen] = useState(false)
  const [error, setError] = useState('')

  const amountNum = Number(amount.replace(/\D/g, '')) || 0
  const isCardPayment = method === 'Carte bancaire'

  function handleSubmit() {
    if (!amountNum) {
      setError('Entrez un montant valide.')
      return
    }
    setError('')
    setModalOpen(true)
  }

  return (
    <>
      <Topbar title="Recharge" subtitle="Rechargez votre compte via mobile money ou carte" />
      <PageContainer>
        <Card className="mx-auto w-full max-w-lg p-6 sm:p-7">
          <p className="mb-3 text-xs font-semibold uppercase tracking-wide text-slate-500">Méthode</p>
          <div className="mb-6 grid grid-cols-2 gap-3">
            {methods.map((m) => (
              <button
                key={m.id}
                onClick={() => setMethod(m.id)}
                className={`flex items-center gap-3 rounded-xl border p-3.5 text-left transition-colors ${
                  method === m.id ? 'border-brand-400 bg-brand-50/60' : 'border-slate-200 hover:bg-slate-50'
                }`}
              >
                <div className={`flex h-10 w-10 items-center justify-center rounded-xl ${m.color} ${m.textColor} text-[10px] font-bold`}>
                  {m.code}
                </div>
                <span className="text-sm font-medium text-slate-800">{m.id}</span>
                {method === m.id && <CheckCircle2 className="ml-auto h-4 w-4 text-brand-600" />}
              </button>
            ))}
          </div>

          <p className="mb-1.5 text-xs font-semibold uppercase tracking-wide text-slate-500">Montant (FCFA)</p>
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
          {error && <p className="mt-1.5 text-xs font-medium text-rose-500">{error}</p>}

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

          <Button fullWidth icon={<CreditCard className="h-4 w-4" />} className="mt-6" onClick={handleSubmit}>
            Recharger
          </Button>
        </Card>
      </PageContainer>

      {isCardPayment ? (
        <CardPaymentModal
          open={modalOpen}
          onClose={() => setModalOpen(false)}
          title={`Recharge via ${method}`}
          summaryLabel="Montant à créditer"
          amount={amountNum}
          confirmLabel="Payer"
          onConfirm={async () => {
            const res = await recharge({ method, amount: amountNum })
            setAmount('')
            return res
          }}
        />
      ) : (
        <ConfirmPinModal
          open={modalOpen}
          onClose={() => setModalOpen(false)}
          title={`Recharge via ${method}`}
          summaryLabel="Montant à créditer"
          amount={amountNum}
          confirmLabel="Confirmer la recharge"
          onConfirm={async () => {
            const res = await recharge({ method, amount: amountNum })
            setAmount('')
            return res
          }}
        />
      )}
    </>
  )
}
