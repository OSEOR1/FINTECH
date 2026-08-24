import { useState } from 'react'
import { CheckCircle2, Lock } from 'lucide-react'
import Modal from './Modal'
import PinPad from './PinPad'
import Button from './Button'
import { formatCFA } from '../../lib/format'

interface ConfirmPinModalProps {
  open: boolean
  onClose: () => void
  title: string
  summaryLabel: string
  amount: number
  confirmLabel?: string
  onConfirm: () => { ref: string } | undefined
}

const CORRECT_PIN = '1234'

export default function ConfirmPinModal({
  open,
  onClose,
  title,
  summaryLabel,
  amount,
  confirmLabel = 'Confirmer',
  onConfirm,
}: ConfirmPinModalProps) {
  const [pin, setPin] = useState('')
  const [error, setError] = useState(false)
  const [step, setStep] = useState<'pin' | 'success'>('pin')
  const [ref, setRef] = useState('')

  function reset() {
    setPin('')
    setError(false)
    setStep('pin')
    setRef('')
  }

  function handleClose() {
    reset()
    onClose()
  }

  function handleSubmit() {
    if (pin.length !== 4) return
    if (pin !== CORRECT_PIN) {
      setError(true)
      return
    }
    const result = onConfirm()
    if (result) {
      setRef(result.ref)
      setStep('success')
    }
  }

  return (
    <Modal open={open} onClose={handleClose} title={step === 'pin' ? title : 'Confirmé'}>
      {step === 'pin' ? (
        <div>
          <div className="mb-4 rounded-xl bg-slate-50 p-4">
            <div className="flex items-center justify-between text-sm">
              <span className="text-slate-500">{summaryLabel}</span>
              <span className="font-semibold text-slate-900">{formatCFA(amount)}</span>
            </div>
          </div>
          <div className="mb-2 flex items-center gap-2 text-xs text-slate-500">
            <Lock className="h-3.5 w-3.5" />
            Entrez votre code PIN à 4 chiffres pour confirmer (indice : 1234)
          </div>
          <div className="mb-5 mt-3">
            <PinPad
              value={pin}
              onChange={(v) => {
                setPin(v)
                setError(false)
              }}
              autoFocus
              error={error}
            />
            {error && <p className="mt-2 text-xs font-medium text-rose-500">Code PIN incorrect. Réessayez.</p>}
          </div>
          <Button fullWidth onClick={handleSubmit} disabled={pin.length !== 4}>
            {confirmLabel}
          </Button>
        </div>
      ) : (
        <div className="flex flex-col items-center py-2 text-center">
          <div className="mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-emerald-50">
            <CheckCircle2 className="h-9 w-9 text-emerald-500" />
          </div>
          <p className="text-base font-semibold text-slate-900">Opération réussie</p>
          <p className="mt-1 text-sm text-slate-500">Référence : {ref}</p>
          <Button fullWidth className="mt-5" onClick={handleClose}>
            Terminé
          </Button>
        </div>
      )}
    </Modal>
  )
}
