import { useState } from 'react'
import { CheckCircle2, Download, Lock, ShieldCheck } from 'lucide-react'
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
  /** Called with the PIN the user just entered (or created) — '' when the
   * account has PIN confirmation disabled. The caller forwards it straight
   * to the API call it's confirming. */
  onConfirm: (pin: string) => Promise<{ ref: string } | undefined>
}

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
  const pinSet = useAppStore((s) => s.pinSet)
  const setPin = useAppStore((s) => s.setPin)
  const pinRequired = user.pinEnabled
  // Enabled but never created on the server yet: the person has to set one
  // before this (or any) operation can go through.
  const needsSetup = pinRequired && !pinSet

  const [pinInput, setPinInput] = useState('')
  const [setupPassword, setSetupPassword] = useState('')
  const [setupPin, setSetupPin] = useState('')
  const [setupPinConfirm, setSetupPinConfirm] = useState('')
  const [setupMismatch, setSetupMismatch] = useState(false)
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
    setPinInput('')
    setSetupPassword('')
    setSetupPin('')
    setSetupPinConfirm('')
    setSetupMismatch(false)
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

  async function submitTransaction(pinValue: string) {
    setApiErrorMessage('')
    setSubmitting(true)
    const snapshot = { title, summaryLabel, amount }
    try {
      const result = await onConfirm(pinValue)
      if (result) {
        setRef(result.ref)
        setSuccessInfo(snapshot)
        setStep('success')
      }
    } catch (err) {
      setApiErrorMessage(isApiError(err) ? t(err.message) : t('Une erreur est survenue. Réessayez.'))
      setPinInput('')
    } finally {
      setSubmitting(false)
    }
  }

  async function handleSubmit() {
    if (submitting) return
    setApiErrorMessage('')

    if (needsSetup) {
      if (!setupPassword) {
        setApiErrorMessage(t('Le mot de passe est requis.'))
        return
      }
      if (setupPin.length !== 4) return
      if (setupPin !== setupPinConfirm) {
        setSetupMismatch(true)
        return
      }
      setSubmitting(true)
      try {
        await setPin(setupPassword, setupPin)
      } catch (err) {
        setApiErrorMessage(isApiError(err) ? t(err.message) : t('Une erreur est survenue. Réessayez.'))
        setSubmitting(false)
        return
      }
      await submitTransaction(setupPin)
      return
    }

    if (pinRequired && pinInput.length !== 4) return
    await submitTransaction(pinRequired ? pinInput : '')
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

  const submitDisabled = submitting || (needsSetup ? setupPin.length !== 4 : pinRequired && pinInput.length !== 4)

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
          {needsSetup ? (
            <>
              <div className="mb-4 flex items-start gap-2 rounded-xl bg-brand-50 px-3.5 py-2.5 text-xs text-brand-700">
                <ShieldCheck className="mt-0.5 h-3.5 w-3.5 shrink-0" />
                {t("Créez d'abord votre code PIN pour confirmer vos opérations. Cette étape ne s'affiche qu'une fois.")}
              </div>
              <div className="mb-4">
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  {t('Mot de passe du compte')}
                </label>
                <input
                  type="password"
                  value={setupPassword}
                  onChange={(e) => {
                    setSetupPassword(e.target.value)
                    setApiErrorMessage('')
                  }}
                  placeholder="••••••••"
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                />
              </div>
              <div className="mb-4">
                <p className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Nouveau code PIN')}</p>
                <PinPad
                  value={setupPin}
                  onChange={(v) => {
                    setSetupPin(v)
                    setSetupMismatch(false)
                  }}
                  autoFocus
                />
              </div>
              <div className="mb-5">
                <p className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Confirmez le code PIN')}</p>
                <PinPad
                  value={setupPinConfirm}
                  onChange={(v) => {
                    setSetupPinConfirm(v)
                    setSetupMismatch(false)
                  }}
                  error={setupMismatch}
                />
                {setupMismatch && <p className="mt-2 text-xs font-medium text-rose-500">{t('Les deux codes PIN ne correspondent pas.')}</p>}
              </div>
            </>
          ) : pinRequired ? (
            <>
              <div className="mb-2 flex items-center gap-2 text-xs text-slate-500">
                <Lock className="h-3.5 w-3.5" />
                {t('Entrez votre code PIN à 4 chiffres pour confirmer')}
              </div>
              <div className="mb-5 mt-3">
                <PinPad
                  value={pinInput}
                  onChange={(v) => {
                    setPinInput(v)
                    setApiErrorMessage('')
                  }}
                  autoFocus
                  error={!!apiErrorMessage}
                />
              </div>
            </>
          ) : (
            <div className="mb-5 flex items-center gap-2 rounded-xl bg-slate-50 px-3.5 py-2.5 text-xs text-slate-500">
              <Lock className="h-3.5 w-3.5 shrink-0" />
              {t('Code PIN désactivé dans vos paramètres de sécurité — confirmation directe.')}
            </div>
          )}
          {apiErrorMessage && <p className="-mt-3 mb-3 text-xs font-medium text-rose-500">{apiErrorMessage}</p>}
          <Button fullWidth onClick={handleSubmit} disabled={submitDisabled}>
            {submitting ? t('Un instant...') : t(needsSetup ? 'Créer mon PIN et confirmer' : confirmLabel)}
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
