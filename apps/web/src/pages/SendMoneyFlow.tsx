import { useEffect, useMemo, useRef, useState } from 'react'
import { useLocation, useNavigate } from 'react-router-dom'
import { ChevronLeft, X, BookUser, Lock, Smartphone, CheckCircle2, Download } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Avatar from '../components/ui/Avatar'
import Stepper from '../components/ui/Stepper'
import PinPad from '../components/ui/PinPad'
import { useAppStore } from '../store/useAppStore'
import { isApiError } from '../auth/AuthContext'
import { dailyTransferLimit, transferFee } from '../data/mockData'
import { formatCFA } from '../lib/format'
import type { Contact } from '../types'

const steps = ['Saisie', 'Confirmation', 'Code PIN', 'Succès']
const CORRECT_PIN = '1234'
const CORRECT_OTP = '123456'

type Step = 1 | 2 | 3 | 4

export default function SendMoneyFlow() {
  const navigate = useNavigate()
  const location = useLocation()
  const contacts = useAppStore((s) => s.contacts)
  const user = useAppStore((s) => s.user)
  const sendMoney = useAppStore((s) => s.sendMoney)

  const preselectedId = (location.state as { contactId?: string } | null)?.contactId

  const [step, setStep] = useState<Step>(1)
  const [phone, setPhone] = useState(() => contacts.find((c) => c.id === preselectedId)?.phone ?? '')
  const [newName, setNewName] = useState('')
  const [amount, setAmount] = useState('')
  const [motif, setMotif] = useState('')
  const [pickerOpen, setPickerOpen] = useState(false)
  const [errors, setErrors] = useState<{ phone?: string; amount?: string; name?: string }>({})

  const [pin, setPin] = useState('')
  const [pinError, setPinError] = useState(false)

  const [otp, setOtp] = useState('')
  const [otpError, setOtpError] = useState(false)
  const [apiError, setApiError] = useState('')
  const [submitting, setSubmitting] = useState(false)
  const [secondsLeft, setSecondsLeft] = useState(272)

  const [result, setResult] = useState<{ ref: string; total: number; recipient: Contact } | null>(null)

  const matchedContact = useMemo(
    () => contacts.find((c) => c.phone.replace(/\s/g, '') === phone.replace(/\s/g, '')),
    [contacts, phone],
  )

  useEffect(() => {
    if (step !== 3) return
    if (secondsLeft <= 0) return
    const t = setInterval(() => setSecondsLeft((s) => s - 1), 1000)
    return () => clearInterval(t)
  }, [step, secondsLeft])

  const minutes = String(Math.floor(secondsLeft / 60)).padStart(2, '0')
  const seconds = String(secondsLeft % 60).padStart(2, '0')

  const amountNum = Number(amount.replace(/\D/g, '')) || 0
  const total = amountNum + transferFee

  function validateStep1() {
    const nextErrors: typeof errors = {}
    if (!phone.trim()) nextErrors.phone = 'Entrez un numéro de destinataire.'
    if (!matchedContact && phone.trim() && !newName.trim()) nextErrors.name = 'Entrez le nom du destinataire.'
    if (!amountNum) nextErrors.amount = 'Entrez un montant valide.'
    else if (total > user.balance) nextErrors.amount = 'Solde insuffisant pour ce transfert.'
    else if (amountNum > dailyTransferLimit) nextErrors.amount = `Le plafond journalier est de ${formatCFA(dailyTransferLimit)}.`
    setErrors(nextErrors)
    return Object.keys(nextErrors).length === 0
  }

  function handleContinue() {
    if (!validateStep1()) return
    setStep(2)
  }

  function handleConfirmPin() {
    if (pin.length !== 4) return
    if (pin !== CORRECT_PIN) {
      setPinError(true)
      return
    }
    setStep(3)
    setSecondsLeft(272)
  }

  async function handleValidateOtp() {
    if (otp.length !== 6 || submitting) return
    if (otp !== CORRECT_OTP) {
      setOtpError(true)
      return
    }
    setApiError('')
    setSubmitting(true)
    try {
      const { ref, total: totalDebited, contact } = await sendMoney({
        phone: phone.trim(),
        name: newName.trim(),
        amount: amountNum,
        motif,
      })
      setResult({ ref, total: totalDebited, recipient: contact })
      setStep(4)
    } catch (err) {
      setApiError(isApiError(err) ? err.message : 'Impossible de finaliser le transfert. Réessayez.')
    } finally {
      setSubmitting(false)
    }
  }

  async function handleDownloadReceipt() {
    if (!result) return
    const { downloadReceiptPdf } = await import('../lib/receipt')
    downloadReceiptPdf({
      documentTitle: 'Reçu de transfert',
      reference: result.ref,
      amountLabel: 'Montant envoyé',
      amount: amountNum,
      accountHolder: user.name,
      accountNumber: user.accountNumber,
      rows: [
        { label: 'Destinataire', value: result.recipient.name },
        { label: 'Téléphone', value: result.recipient.phone },
        ...(motif.trim() ? [{ label: 'Motif', value: motif.trim() }] : []),
        { label: 'Frais de transfert', value: formatCFA(transferFee) },
        { label: 'Total débité', value: formatCFA(result.total) },
      ],
    })
  }

  function handleBack() {
    if (step === 1) {
      navigate('/transferts')
    } else if (step === 4) {
      navigate('/dashboard')
    } else {
      setStep((s) => (s - 1) as Step)
    }
  }

  const recipientName = matchedContact?.name ?? newName

  return (
    <>
      <Topbar title="Transferts" subtitle="Envoi d'argent sécurisé et instantané" />
      <PageContainer>
        <Card className="mx-auto w-full max-w-lg p-6 sm:p-7">
          <div className="mb-6 flex items-center justify-between">
            <button onClick={handleBack} className="rounded-full p-1.5 text-slate-500 hover:bg-slate-100">
              {step === 4 ? <X className="h-5 w-5" /> : <ChevronLeft className="h-5 w-5" />}
            </button>
            <h2 className="text-base font-semibold text-slate-900">
              {step === 1 && "Envoyer de l'argent"}
              {step === 2 && 'Récapitulatif'}
              {step === 3 && 'Vérification OTP'}
              {step === 4 && 'Transfert effectué'}
            </h2>
            <div className="w-7" />
          </div>

          <div className="mb-7">
            <Stepper steps={steps} current={step} />
          </div>

          {step === 1 && (
            <div className="space-y-4">
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  Destinataire
                </label>
                <div className="flex items-center gap-2">
                  <input
                    value={phone}
                    onChange={(e) => {
                      setPhone(e.target.value)
                      setErrors((er) => ({ ...er, phone: undefined }))
                    }}
                    placeholder="+228 90 12 34 56"
                    className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
                      errors.phone ? 'border-rose-400' : 'border-slate-200'
                    }`}
                  />
                  <button
                    type="button"
                    onClick={() => setPickerOpen((v) => !v)}
                    className="flex h-[42px] w-[42px] shrink-0 items-center justify-center rounded-xl border border-slate-200 text-slate-500 hover:bg-slate-50"
                  >
                    <BookUser className="h-[18px] w-[18px]" />
                  </button>
                </div>
                {errors.phone && <p className="mt-1.5 text-xs font-medium text-rose-500">{errors.phone}</p>}

                {pickerOpen && (
                  <div className="mt-2 max-h-56 overflow-y-auto rounded-xl border border-slate-100 bg-white shadow-card">
                    {contacts.map((c) => (
                      <button
                        key={c.id}
                        onClick={() => {
                          setPhone(c.phone)
                          setPickerOpen(false)
                          setErrors((er) => ({ ...er, phone: undefined, name: undefined }))
                        }}
                        className="flex w-full items-center gap-3 px-3.5 py-2.5 text-left hover:bg-slate-50"
                      >
                        <Avatar initials={c.initials} size="sm" tone="brand" />
                        <div className="min-w-0">
                          <p className="truncate text-sm font-medium text-slate-800">{c.name}</p>
                          <p className="truncate text-xs text-slate-400">{c.phone}</p>
                        </div>
                      </button>
                    ))}
                  </div>
                )}
              </div>

              {matchedContact ? (
                <div className="flex items-center gap-3 rounded-xl bg-slate-50 p-3.5">
                  <Avatar initials={matchedContact.initials} tone="brand" />
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-semibold text-slate-900">{matchedContact.name}</p>
                    <p className="truncate text-xs text-slate-400">
                      {matchedContact.phone} · {matchedContact.accountRef}
                    </p>
                  </div>
                  <CheckCircle2 className="h-5 w-5 shrink-0 text-emerald-500" />
                </div>
              ) : (
                phone.trim() && (
                  <div>
                    <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                      Nom du destinataire
                    </label>
                    <input
                      value={newName}
                      onChange={(e) => {
                        setNewName(e.target.value)
                        setErrors((er) => ({ ...er, name: undefined }))
                      }}
                      placeholder="ex. Kokou Adjovi"
                      className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
                        errors.name ? 'border-rose-400' : 'border-slate-200'
                      }`}
                    />
                    {errors.name && <p className="mt-1.5 text-xs font-medium text-rose-500">{errors.name}</p>}
                  </div>
                )
              )}

              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  Montant (FCFA)
                </label>
                <div className="flex items-center gap-2">
                  <input
                    value={amount}
                    onChange={(e) => {
                      setAmount(e.target.value.replace(/\D/g, ''))
                      setErrors((er) => ({ ...er, amount: undefined }))
                    }}
                    inputMode="numeric"
                    placeholder="25 000"
                    className={`w-full rounded-xl border px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
                      errors.amount ? 'border-rose-400' : 'border-slate-200'
                    }`}
                  />
                  <span className="shrink-0 rounded-xl bg-slate-100 px-3 py-2.5 text-xs font-semibold text-slate-500">FCFA</span>
                </div>
                {errors.amount && <p className="mt-1.5 text-xs font-medium text-rose-500">{errors.amount}</p>}
                <p className="mt-1.5 text-xs text-slate-400">Plafond journalier : {formatCFA(dailyTransferLimit)}</p>
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  Motif (optionnel)
                </label>
                <input
                  value={motif}
                  onChange={(e) => setMotif(e.target.value)}
                  placeholder="ex. Remboursement repas..."
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                />
              </div>

              <div className="flex items-center justify-between rounded-xl bg-amber-50 px-4 py-3">
                <span className="text-sm text-amber-800">Frais de transfert</span>
                <span className="text-sm font-semibold text-amber-800">{formatCFA(transferFee)}</span>
              </div>

              <Button fullWidth onClick={handleContinue}>
                Continuer →
              </Button>
            </div>
          )}

          {step === 2 && (
            <div className="space-y-4">
              <div className="flex items-center gap-3 rounded-xl bg-slate-50 p-3.5">
                <Avatar initials={matchedContact?.initials ?? (newName.slice(0, 2).toUpperCase() || '??')} tone="brand" />
                <div className="min-w-0">
                  <p className="truncate text-sm font-semibold text-slate-900">{recipientName || 'Destinataire'}</p>
                  <p className="truncate text-xs text-slate-400">{matchedContact?.accountRef ?? phone}</p>
                </div>
              </div>

              <div className="space-y-2 rounded-xl border border-slate-100 p-4">
                <div className="flex justify-between text-sm">
                  <span className="text-slate-500">Montant envoyé</span>
                  <span className="font-semibold text-slate-900">{formatCFA(amountNum)}</span>
                </div>
                <div className="flex justify-between text-sm">
                  <span className="text-slate-500">Frais</span>
                  <span className="font-semibold text-slate-900">{formatCFA(transferFee)}</span>
                </div>
                {motif && (
                  <div className="flex justify-between text-sm">
                    <span className="text-slate-500">Motif</span>
                    <span className="font-semibold text-slate-900">{motif}</span>
                  </div>
                )}
                <div className="mt-2 flex justify-between border-t border-slate-100 pt-2 text-sm">
                  <span className="font-medium text-slate-700">Total débité</span>
                  <span className="font-bold text-brand-700">{formatCFA(total)}</span>
                </div>
              </div>

              <div className="flex items-start gap-2 rounded-xl bg-brand-50 p-3.5 text-sm text-brand-800">
                <Lock className="mt-0.5 h-4 w-4 shrink-0" />
                Validez avec votre code PIN à 4 chiffres. Le transfert est instantané et irréversible.
              </div>

              <div>
                <label className="mb-2 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  Code PIN <span className="normal-case text-slate-400">(indice : 1234)</span>
                </label>
                <PinPad
                  value={pin}
                  onChange={(v) => {
                    setPin(v)
                    setPinError(false)
                  }}
                  error={pinError}
                  autoFocus
                />
                {pinError && <p className="mt-2 text-xs font-medium text-rose-500">Code PIN incorrect. Réessayez.</p>}
              </div>

              <Button fullWidth onClick={handleConfirmPin} disabled={pin.length !== 4}>
                Confirmer le transfert
              </Button>
              <Button fullWidth variant="secondary" onClick={() => navigate('/transferts')}>
                Annuler
              </Button>
            </div>
          )}

          {step === 3 && (
            <div className="flex flex-col items-center py-2 text-center">
              <div className="mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-brand-50">
                <Smartphone className="h-8 w-8 text-brand-600" />
              </div>
              <p className="text-base font-semibold text-slate-900">Code envoyé par SMS</p>
              <p className="mt-1 text-sm text-slate-500">
                Entrez le code reçu au {user.phone.slice(0, 9)} •• •• {user.phone.slice(-2)}
              </p>

              <div className="mt-6">
                <PinPad
                  length={6}
                  masked={false}
                  value={otp}
                  onChange={(v) => {
                    setOtp(v)
                    setOtpError(false)
                  }}
                  error={otpError}
                  autoFocus
                />
              </div>
              {otpError && <p className="mt-2 text-xs font-medium text-rose-500">Code incorrect. Réessayez.</p>}
              {apiError && <p className="mt-2 text-xs font-medium text-rose-500">{apiError}</p>}
              <p className="mt-1 text-xs text-slate-400">indice : 123456</p>

              <p className="mt-4 text-sm text-slate-500">
                Expire dans <span className="font-semibold text-slate-700">{minutes}:{seconds}</span>
              </p>

              <Button fullWidth className="mt-5" onClick={handleValidateOtp} disabled={otp.length !== 6 || submitting}>
                {submitting ? 'Un instant...' : 'Valider le code'}
              </Button>

              <button
                onClick={() => {
                  setSecondsLeft(272)
                  setOtp('')
                  setOtpError(false)
                  setApiError('')
                }}
                className="mt-4 text-sm text-slate-500"
              >
                Pas reçu ? <span className="font-semibold text-brand-600">Renvoyer le code</span>
              </button>
            </div>
          )}

          {step === 4 && result && (
            <div className="flex flex-col items-center py-2 text-center">
              <div className="mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-emerald-50">
                <CheckCircle2 className="h-9 w-9 text-emerald-500" />
              </div>
              <p className="text-xl font-bold text-slate-900">{formatCFA(amountNum)} envoyés !</p>
              <p className="mt-1 text-sm text-slate-500">{result.recipient.name} a été notifié instantanément</p>

              <div className="mt-5 w-full space-y-2 rounded-xl bg-slate-50 p-4 text-left">
                <div className="flex justify-between text-sm">
                  <span className="text-slate-500">Référence de transaction</span>
                </div>
                <p className="text-sm font-semibold text-slate-900">{result.ref}</p>
                <div className="flex justify-between border-t border-slate-100 pt-2 text-sm">
                  <span className="text-slate-500">Montant</span>
                  <span className="font-semibold text-slate-900">{formatCFA(amountNum)}</span>
                </div>
                <div className="flex justify-between text-sm">
                  <span className="text-slate-500">Frais</span>
                  <span className="font-semibold text-slate-900">{formatCFA(transferFee)}</span>
                </div>
                <div className="flex justify-between text-sm">
                  <span className="text-slate-500">Date</span>
                  <span className="font-semibold text-slate-900">{new Date().toLocaleString('fr-FR')}</span>
                </div>
              </div>

              <Button fullWidth icon={<Download className="h-4 w-4" />} className="mt-5" onClick={handleDownloadReceipt}>
                Télécharger le reçu
              </Button>
              <Button fullWidth variant="secondary" className="mt-2" onClick={() => navigate('/dashboard')}>
                Retour au tableau de bord
              </Button>
            </div>
          )}
        </Card>
      </PageContainer>
    </>
  )
}
