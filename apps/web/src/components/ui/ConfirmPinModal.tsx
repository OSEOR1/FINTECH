import { useState } from 'react'
import { CheckCircle2, Download, Lock } from 'lucide-react'
import Modal from './Modal'
import PinPad from './PinPad'
import Button from './Button'
import { formatCFA } from '../../lib/format'
import { isApiError } from '../../auth/AuthContext'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'

interface ConfirmPinModalProps {
  open: boolean
  onClose: () => void
  title: string
  summaryLabel: string
  amount: number
  confirmLabel?: string
  onConfirm: () => Promise<{ ref: string } | undefined>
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
  const t = useT()
  const user = useAppStore((s) => s.user)
  const pinRequired = user.pinEnabled
  const [pin, setPin] = useState('')
  const [pinError, setPinError] = useState(false)
  const [apiErrorMessage, setApiErrorMessage] = useState('')
  const [submitting, setSubmitting] = useState(false)
  const [step, setStep] = useState<'pin' | 'success'>('pin')
  const [ref, setRef] = useState('')
  // Snapshot of title/summaryLabel/amount taken the instant confirmation is
  // submitted: the calling page's onConfirm often resets its own form state
  // (e.g. clearing the amount input) right after resolving, so reading the
  // live props again for the receipt would show 0 — this keeps the receipt
  // accurate regardless of what the caller does afterwards.
  const [successInfo, setSuccessInfo] = useState<{ title: string; summaryLabel: string; amount: number } | null>(null)

  function reset() {
    setPin('')
    setPinError(false)
    setApiErrorMessage('')
    setSubmitting(false)
    setStep('pin')
    setRef('')
    setSuccessInfo(null)
  }

  function handleClose() {
    reset()
    onClose()
  }

  async function handleSubmit() {
    if (submitting) return
    if (pinRequired) {
      if (pin.length !== 4) return
      if (pin !== CORRECT_PIN) {
        setPinError(true)
        return
      }
    }
    setApiErrorMessage('')
    setSubmitting(true)
    const snapshot = { title, summaryLabel, amount }
    try {
      const result = await onConfirm()
      if (result) {
        setRef(result.ref)
        setSuccessInfo(snapshot)
        setStep('success')
      }
    } catch (err) {
      setApiErrorMessage(isApiError(err) ? t(err.message) : t("Une erreur est survenue. Réessayez."))
    } finally {
      setSubmitting(false)
    }
  }

  async function handleDownloadReceipt() {
    if (!successInfo) return
    // jsPDF (and the html2canvas it bundles) is only fetched the moment a
    // receipt is actually requested, so it never weighs down the app's
    // initial load.
    const { downloadReceiptPdf } = await import('../../lib/receipt')
    downloadReceiptPdf({
      documentTitle: successInfo.title,
      reference: ref,
      amountLabel: successInfo.summaryLabel,
      amount: successInfo.amount,
      accountHolder: user.name,
      accountNumber: user.accountNumber,
      rows: [{ label: 'Description', value: successInfo.title }],
    })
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
          {pinRequired ? (
            <>
              <div className="mb-2 flex items-center gap-2 text-xs text-slate-500">
                <Lock className="h-3.5 w-3.5" />
                {t('Entrez votre code PIN à 4 chiffres pour confirmer')} ({t('indice')} : 1234)
              </div>
              <div className="mb-5 mt-3">
                <PinPad
                  value={pin}
                  onChange={(v) => {
                    setPin(v)
                    setPinError(false)
                    setApiErrorMessage('')
                  }}
                  autoFocus
                  error={pinError || !!apiErrorMessage}
                />
                {pinError && <p className="mt-2 text-xs font-medium text-rose-500">{t('Code PIN incorrect. Réessayez.')}</p>}
              </div>
            </>
          ) : (
            <div className="mb-5 flex items-center gap-2 rounded-xl bg-slate-50 px-3.5 py-2.5 text-xs text-slate-500">
              <Lock className="h-3.5 w-3.5 shrink-0" />
              {t('Code PIN désactivé dans vos paramètres de sécurité — confirmation directe.')}
            </div>
          )}
          {apiErrorMessage && <p className="-mt-3 mb-3 text-xs font-medium text-rose-500">{apiErrorMessage}</p>}
          <Button fullWidth onClick={handleSubmit} disabled={(pinRequired && pin.length !== 4) || submitting}>
            {submitting ? t('Un instant...') : t(confirmLabel)}
          </Button>
        </div>
      ) : (
        <div className="flex flex-col items-center py-2 text-center">
          <div className="mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-emerald-50">
            <CheckCircle2 className="h-9 w-9 text-emerald-500" />
          </div>
          <p className="text-base font-semibold text-slate-900">{t('Opération réussie')}</p>
          <p className="mt-1 text-sm text-slate-500">{t('Référence')} : {ref}</p>
          <Button fullWidth icon={<Download className="h-4 w-4" />} className="mt-5" onClick={handleDownloadReceipt}>
            {t('Télécharger le reçu')}
          </Button>
          <Button fullWidth variant="secondary" className="mt-2" onClick={handleClose}>
            {t('Terminé')}
          </Button>
        </div>
      )}
    </Modal>
  )
}
