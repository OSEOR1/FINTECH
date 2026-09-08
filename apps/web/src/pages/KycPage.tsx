import { useState } from 'react'
import { KeyRound, ShieldCheck } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Modal from '../components/ui/Modal'
import PinPad from '../components/ui/PinPad'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { isApiError } from '../auth/AuthContext'
import type { KycLevelStatus } from '../types'

const statusStyles: Record<KycLevelStatus, { badge: string; border: string }> = {
  verified: { badge: 'bg-emerald-50 text-emerald-700', border: 'border-emerald-100' },
  active: { badge: 'bg-brand-50 text-brand-700', border: 'border-brand-200' },
  incomplete: { badge: 'bg-slate-100 text-slate-500', border: 'border-slate-100' },
}

const statusLabel: Record<KycLevelStatus, string> = {
  verified: '✓ Vérifié',
  active: 'Actif',
  incomplete: 'Non complété',
}

export default function KycPage() {
  const t = useT()
  const user = useAppStore((s) => s.user)
  const kycLevels = useAppStore((s) => s.kycLevels)
  const toggleSecurity = useAppStore((s) => s.toggleSecurity)
  const pinSet = useAppStore((s) => s.pinSet)
  const setPin = useAppStore((s) => s.setPin)
  const pushToast = useAppStore((s) => s.pushToast)

  const [pinModalOpen, setPinModalOpen] = useState(false)
  const [pinPassword, setPinPassword] = useState('')
  const [newPin, setNewPin] = useState('')
  const [newPinConfirm, setNewPinConfirm] = useState('')
  const [pinMismatch, setPinMismatch] = useState(false)
  const [pinFormError, setPinFormError] = useState('')
  const [savingPin, setSavingPin] = useState(false)

  async function handleToggle(key: 'pinEnabled' | 'twoFaEnabled') {
    try {
      await toggleSecurity(key)
    } catch (err) {
      pushToast({ title: 'Échec', description: isApiError(err) ? err.message : 'Réessayez.', tone: 'error' })
    }
  }

  function closePinModal() {
    setPinModalOpen(false)
    setPinPassword('')
    setNewPin('')
    setNewPinConfirm('')
    setPinMismatch(false)
    setPinFormError('')
    setSavingPin(false)
  }

  async function handleSavePin() {
    if (savingPin) return
    if (!pinPassword) {
      setPinFormError('Le mot de passe est requis.')
      return
    }
    if (newPin.length !== 4) return
    if (newPin !== newPinConfirm) {
      setPinMismatch(true)
      return
    }
    setPinFormError('')
    setSavingPin(true)
    try {
      await setPin(pinPassword, newPin)
      closePinModal()
    } catch (err) {
      setPinFormError(isApiError(err) ? err.message : 'Impossible de définir le code PIN. Réessayez.')
      setSavingPin(false)
    }
  }

  return (
    <>
      <Topbar title="KYC & sécurité" subtitle="Vérifiez votre identité et sécurisez votre compte" />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-5 flex items-center gap-2 rounded-xl bg-emerald-50 px-4 py-3 text-emerald-700">
            <ShieldCheck className="h-5 w-5" />
            <span className="text-sm font-medium">{t(user.levelLabel)} {t('actif')}</span>
          </div>

          <p className="mb-3 text-base font-semibold text-slate-900">{t('Niveaux de vérification')}</p>
          <div className="space-y-3">
            {kycLevels.map((level) => (
              <div key={level.level} className={`rounded-xl border p-4 ${statusStyles[level.status].border}`}>
                <div className="flex items-start justify-between gap-3">
                  <div>
                    <p className="text-sm font-semibold text-slate-900">{t(level.title)}</p>
                    <p className="mt-0.5 text-xs text-slate-500">{t(level.detail)}</p>
                  </div>
                  <span className={`shrink-0 rounded-full px-2.5 py-1 text-xs font-medium ${statusStyles[level.status].badge}`}>
                    {t(statusLabel[level.status])}
                  </span>
                </div>
                {level.status === 'incomplete' && (
                  <Button
                    className="mt-3"
                    onClick={() =>
                      pushToast({ title: 'Vérification lancée', description: 'Téléversez votre justificatif de domicile.', tone: 'info' })
                    }
                  >
                    {t('Compléter mon profil')} →
                  </Button>
                )}
              </div>
            ))}
          </div>
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">{t('Sécurité du compte')}</p>
          <div className="divide-y divide-slate-100">
            <div className="flex items-center justify-between py-3.5">
              <div>
                <p className="text-sm font-medium text-slate-800">{t('Code PIN')}</p>
                <p className="text-xs text-slate-400">
                  {t('Requis pour valider vos transactions')}
                  {user.pinEnabled && !pinSet && ` — ${t('aucun code défini')}`}
                </p>
              </div>
              <div className="flex items-center gap-2">
                <Button
                  variant="secondary"
                  className="!px-3 !py-1.5 !text-xs"
                  icon={<KeyRound className="h-3.5 w-3.5" />}
                  onClick={() => setPinModalOpen(true)}
                >
                  {t(pinSet ? 'Changer' : 'Définir')}
                </Button>
                <ToggleSwitch checked={user.pinEnabled} onChange={() => handleToggle('pinEnabled')} />
              </div>
            </div>
            <div className="flex items-center justify-between py-3.5">
              <div>
                <p className="text-sm font-medium text-slate-800">{t('Authentification 2FA (SMS)')}</p>
                <p className="text-xs text-slate-400">{t('Code de vérification envoyé par SMS')}</p>
              </div>
              <ToggleSwitch checked={user.twoFaEnabled} onChange={() => handleToggle('twoFaEnabled')} />
            </div>
          </div>
        </Card>
      </PageContainer>

      <Modal open={pinModalOpen} onClose={closePinModal} title={pinSet ? 'Changer votre code PIN' : 'Définir votre code PIN'}>
        <div className="space-y-4">
          <p className="text-xs text-slate-500">
            {t('Ce code vous sera demandé pour confirmer vos recharges, retraits, transferts et paiements de factures.')}
          </p>
          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
              {t('Mot de passe du compte')}
            </label>
            <input
              type="password"
              value={pinPassword}
              onChange={(e) => {
                setPinPassword(e.target.value)
                setPinFormError('')
              }}
              placeholder="••••••••"
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
          </div>
          <div>
            <p className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Nouveau code PIN')}</p>
            <PinPad
              value={newPin}
              onChange={(v) => {
                setNewPin(v)
                setPinMismatch(false)
              }}
            />
          </div>
          <div>
            <p className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Confirmez le code PIN')}</p>
            <PinPad
              value={newPinConfirm}
              onChange={(v) => {
                setNewPinConfirm(v)
                setPinMismatch(false)
              }}
              error={pinMismatch}
            />
            {pinMismatch && <p className="mt-2 text-xs font-medium text-rose-500">{t('Les deux codes PIN ne correspondent pas.')}</p>}
          </div>
          {pinFormError && <p className="text-xs font-medium text-rose-500">{t(pinFormError)}</p>}
          <Button fullWidth onClick={handleSavePin} disabled={savingPin || newPin.length !== 4}>
            {savingPin ? t('Un instant...') : t('Enregistrer le code PIN')}
          </Button>
        </div>
      </Modal>
    </>
  )
}

function ToggleSwitch({ checked, onChange }: { checked: boolean; onChange: () => void }) {
  return (
    <button
      onClick={onChange}
      className={`relative h-6 w-11 shrink-0 rounded-full transition-colors ${checked ? 'bg-brand-600' : 'bg-slate-200'}`}
    >
      <span
        className={`absolute top-0.5 h-5 w-5 rounded-full bg-white shadow transition-transform ${
          checked ? 'translate-x-[22px]' : 'translate-x-0.5'
        }`}
      />
    </button>
  )
}
