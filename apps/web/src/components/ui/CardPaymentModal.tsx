import { useState } from 'react'
import { CheckCircle2, Download, Lock } from 'lucide-react'
import Modal from './Modal'
import Button from './Button'
import { formatCFA } from '../../lib/format'
import { isApiError } from '../../auth/AuthContext'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'

interface CardPaymentModalProps {
  open: boolean
  onClose: () => void
  title: string
  summaryLabel: string
  amount: number
  confirmLabel?: string
  onConfirm: () => Promise<{ ref: string } | undefined>
}

type CardBrand = 'visa' | 'mastercard'

const brands: { id: CardBrand; label: string }[] = [
  { id: 'visa', label: 'Visa' },
  { id: 'mastercard', label: 'Mastercard' },
]

function detectBrand(digits: string): CardBrand | null {
  if (/^4/.test(digits)) return 'visa'
  if (/^5[1-5]/.test(digits) || /^2(2[2-9][1-9]|2[3-9]\d|[3-6]\d\d|7[01]\d|720)/.test(digits)) return 'mastercard'
  return null
}

function luhnValid(digits: string): boolean {
  let sum = 0
  let double = false
  for (let i = digits.length - 1; i >= 0; i--) {
    let d = Number(digits[i])
    if (double) {
      d *= 2
      if (d > 9) d -= 9
    }
    sum += d
    double = !double
  }
  return sum % 10 === 0
}

function formatCardNumber(raw: string): string {
  const digits = raw.replace(/\D/g, '').slice(0, 16)
  return digits.replace(/(.{4})/g, '$1 ').trim()
}

function formatExpiry(raw: string): string {
  const digits = raw.replace(/\D/g, '').slice(0, 4)
  if (digits.length <= 2) return digits
  return `${digits.slice(0, 2)}/${digits.slice(2)}`
}

const CARD_YEAR_BASE = 2000

interface FormErrors {
  brand?: string
  number?: string
  name?: string
  expiry?: string
  cvv?: string
}

export default function CardPaymentModal({
  open,
  onClose,
  title,
  summaryLabel,
  amount,
  confirmLabel = 'Payer',
  onConfirm,
}: CardPaymentModalProps) {
  const t = useT()
  const user = useAppStore((s) => s.user)

  const [brand, setBrand] = useState<CardBrand | null>(null)
  const [number, setNumber] = useState('')
  const [name, setName] = useState('')
  const [expiry, setExpiry] = useState('')
  const [cvv, setCvv] = useState('')
  const [errors, setErrors] = useState<FormErrors>({})
  const [apiErrorMessage, setApiErrorMessage] = useState('')
  const [submitting, setSubmitting] = useState(false)
  const [step, setStep] = useState<'form' | 'success'>('form')
  const [ref, setRef] = useState('')
  const [successInfo, setSuccessInfo] = useState<{ title: string; summaryLabel: string; amount: number } | null>(null)

  const digits = number.replace(/\D/g, '')
  const detectedBrand = detectBrand(digits)
  const activeBrand = brand ?? detectedBrand

  function reset() {
    setBrand(null)
    setNumber('')
    setName('')
    setExpiry('')
    setCvv('')
    setErrors({})
    setApiErrorMessage('')
    setSubmitting(false)
    setStep('form')
    setRef('')
    setSuccessInfo(null)
  }

  function handleClose() {
    reset()
    onClose()
  }

  function validate(): boolean {
    const next: FormErrors = {}
    if (!activeBrand) next.brand = 'Choisissez le type de carte.'
    if (digits.length !== 16) next.number = 'Le numéro de carte doit contenir 16 chiffres.'
    else if (!luhnValid(digits)) next.number = 'Ce numéro de carte est invalide.'
    if (!name.trim()) next.name = 'Entrez le nom du titulaire.'

    const [mm, yy] = expiry.split('/')
    const month = Number(mm)
    const year = yy ? CARD_YEAR_BASE + Number(yy) : NaN
    if (!mm || !yy || yy.length !== 2 || month < 1 || month > 12) {
      next.expiry = 'Date invalide (MM/AA).'
    } else {
      const now = new Date()
      const expiryDate = new Date(year, month, 0)
      if (expiryDate < new Date(now.getFullYear(), now.getMonth(), 1)) {
        next.expiry = 'Cette carte est expirée.'
      }
    }

    if (!/^\d{3}$/.test(cvv)) next.cvv = 'CVV invalide.'

    setErrors(next)
    return Object.keys(next).length === 0
  }

  async function handleSubmit() {
    if (submitting) return
    if (!validate()) return

    setApiErrorMessage('')
    setSubmitting(true)
    const snapshot = { title, summaryLabel, amount }
    try {
      // A short, purely cosmetic delay so the flow reads like a real card
      // authorization rather than an instant local mutation.
      await new Promise((resolve) => setTimeout(resolve, 900))
      const result = await onConfirm()
      if (result) {
        setRef(result.ref)
        setSuccessInfo(snapshot)
        setStep('success')
      }
    } catch (err) {
      setApiErrorMessage(isApiError(err) ? t(err.message) : t('Le paiement a échoué. Réessayez.'))
    } finally {
      setSubmitting(false)
    }
  }

  async function handleDownloadReceipt() {
    if (!successInfo) return
    const { downloadReceiptPdf } = await import('../../lib/receipt')
    downloadReceiptPdf({
      documentTitle: successInfo.title,
      reference: ref,
      amountLabel: successInfo.summaryLabel,
      amount: successInfo.amount,
      accountHolder: user.name,
      accountNumber: user.accountNumber,
      rows: [
        { label: 'Description', value: successInfo.title },
        { label: 'Moyen de paiement', value: `${activeBrand === 'visa' ? 'Visa' : 'Mastercard'} •••• ${digits.slice(-4)}` },
      ],
    })
  }

  return (
    <Modal open={open} onClose={handleClose} title={step === 'form' ? title : 'Confirmé'} maxWidth="max-w-md">
      {step === 'form' ? (
        <div>
          <div className="mb-4 rounded-xl bg-slate-50 p-4">
            <div className="flex items-center justify-between text-sm">
              <span className="text-slate-500">{t(summaryLabel)}</span>
              <span className="font-semibold text-slate-900">{formatCFA(amount)}</span>
            </div>
          </div>

          {/* Live card preview */}
          <div
            className={`mb-5 rounded-2xl p-4 text-white shadow-lg transition-colors ${
              activeBrand === 'mastercard'
                ? 'bg-gradient-to-br from-slate-800 via-slate-900 to-black'
                : 'bg-gradient-to-br from-brand-600 via-brand-700 to-brand-900'
            }`}
          >
            <div className="flex items-center justify-between">
              <div className="h-5 w-7 rounded-[3px] bg-gradient-to-br from-amber-200 to-amber-400" />
              {activeBrand === 'mastercard' ? (
                <div className="flex items-center">
                  <div className="h-6 w-6 rounded-full bg-rose-500/90" />
                  <div className="-ml-2.5 h-6 w-6 rounded-full bg-amber-400/90 mix-blend-screen" />
                </div>
              ) : (
                <span className="text-lg font-black italic tracking-tight">VISA</span>
              )}
            </div>
            <p className="mt-5 font-mono text-lg tracking-widest">
              {digits.padEnd(16, '•').replace(/(.{4})/g, '$1 ').trim()}
            </p>
            <div className="mt-4 flex items-end justify-between">
              <div className="min-w-0">
                <p className="text-[9px] uppercase tracking-wide text-white/60">{t('Titulaire')}</p>
                <p className="truncate text-sm font-medium uppercase">{name || '—'}</p>
              </div>
              <div className="shrink-0 text-right">
                <p className="text-[9px] uppercase tracking-wide text-white/60">{t('Exp.')}</p>
                <p className="text-sm font-medium">{expiry || 'MM/AA'}</p>
              </div>
            </div>
          </div>

          <p className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Type de carte')}</p>
          <div className="mb-4 grid grid-cols-2 gap-2">
            {brands.map((b) => (
              <button
                key={b.id}
                type="button"
                onClick={() => setBrand(b.id)}
                className={`rounded-xl border px-3 py-2.5 text-sm font-medium transition-colors ${
                  activeBrand === b.id
                    ? 'border-brand-400 bg-brand-50/60 text-brand-700'
                    : 'border-slate-200 text-slate-600 hover:bg-slate-50'
                }`}
              >
                {b.label}
              </button>
            ))}
          </div>
          {errors.brand && <p className="-mt-2.5 mb-3 text-xs font-medium text-rose-500">{t(errors.brand)}</p>}

          <div className="space-y-3.5">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                {t('Numéro de carte')}
              </label>
              <input
                value={formatCardNumber(number)}
                onChange={(e) => {
                  setNumber(e.target.value)
                  setErrors((er) => ({ ...er, number: undefined }))
                }}
                inputMode="numeric"
                placeholder="4242 4242 4242 4242"
                maxLength={19}
                className={`w-full rounded-xl border px-3.5 py-2.5 font-mono text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
                  errors.number ? 'border-rose-400' : 'border-slate-200'
                }`}
              />
              {errors.number && <p className="mt-1 text-xs font-medium text-rose-500">{t(errors.number)}</p>}
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                {t('Nom du titulaire')}
              </label>
              <input
                value={name}
                onChange={(e) => {
                  setName(e.target.value)
                  setErrors((er) => ({ ...er, name: undefined }))
                }}
                placeholder="ex. AFI KOAMI"
                className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
                  errors.name ? 'border-rose-400' : 'border-slate-200'
                }`}
              />
              {errors.name && <p className="mt-1 text-xs font-medium text-rose-500">{t(errors.name)}</p>}
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  {t('Expiration')}
                </label>
                <input
                  value={expiry}
                  onChange={(e) => {
                    setExpiry(formatExpiry(e.target.value))
                    setErrors((er) => ({ ...er, expiry: undefined }))
                  }}
                  inputMode="numeric"
                  placeholder="MM/AA"
                  maxLength={5}
                  className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
                    errors.expiry ? 'border-rose-400' : 'border-slate-200'
                  }`}
                />
                {errors.expiry && <p className="mt-1 text-xs font-medium text-rose-500">{t(errors.expiry)}</p>}
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase tracking-wide text-slate-500">CVV</label>
                <input
                  value={cvv}
                  onChange={(e) => {
                    setCvv(e.target.value.replace(/\D/g, '').slice(0, 3))
                    setErrors((er) => ({ ...er, cvv: undefined }))
                  }}
                  inputMode="numeric"
                  placeholder="123"
                  maxLength={3}
                  className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
                    errors.cvv ? 'border-rose-400' : 'border-slate-200'
                  }`}
                />
                {errors.cvv && <p className="mt-1 text-xs font-medium text-rose-500">{t(errors.cvv)}</p>}
              </div>
            </div>
          </div>

          {apiErrorMessage && <p className="mt-3 text-xs font-medium text-rose-500">{apiErrorMessage}</p>}

          <div className="mt-4 flex items-center gap-2 text-xs text-slate-400">
            <Lock className="h-3.5 w-3.5" />
            {t('Paiement chiffré et sécurisé')}
          </div>

          <Button fullWidth className="mt-4" onClick={handleSubmit} disabled={submitting}>
            {submitting ? t('Traitement du paiement...') : `${t(confirmLabel)} ${formatCFA(amount)}`}
          </Button>
        </div>
      ) : (
        <div className="flex flex-col items-center py-2 text-center">
          <div className="mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-emerald-50">
            <CheckCircle2 className="h-9 w-9 text-emerald-500" />
          </div>
          <p className="text-base font-semibold text-slate-900">{t('Paiement réussi')}</p>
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
