import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { AlertTriangle, LogOut, ShieldCheck, Trash2, Wallet2 } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Avatar from '../components/ui/Avatar'
import Modal from '../components/ui/Modal'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { isApiError, useAuth } from '../auth/AuthContext'

const languages = [
  { value: 'Français', label: 'Français' },
  { value: 'English', label: 'English' },
  { value: 'Ewé', label: 'Ewé (bientôt disponible)', disabled: true },
]

export default function SettingsPage() {
  const navigate = useNavigate()
  const t = useT()
  const { logout, deleteAccount } = useAuth()
  const user = useAppStore((s) => s.user)
  const updateProfile = useAppStore((s) => s.updateProfile)
  const toggleSecurity = useAppStore((s) => s.toggleSecurity)
  const pushToast = useAppStore((s) => s.pushToast)

  const [name, setName] = useState(user.name)
  const [email, setEmail] = useState(user.email)
  const [phone, setPhone] = useState(user.phone)
  const [saving, setSaving] = useState(false)
  const [changingLanguage, setChangingLanguage] = useState(false)

  const [deleteOpen, setDeleteOpen] = useState(false)
  const [deletePassword, setDeletePassword] = useState('')
  const [deleteError, setDeleteError] = useState('')
  const [deleting, setDeleting] = useState(false)

  async function handleSave() {
    setSaving(true)
    try {
      await updateProfile({ name, email, phone })
    } catch (err) {
      pushToast({ title: 'Échec de la mise à jour', description: isApiError(err) ? err.message : 'Réessayez.', tone: 'error' })
    } finally {
      setSaving(false)
    }
  }

  // The language picker applies as soon as it's chosen — bundling it with
  // the rest of the profile behind "Save changes" was exactly why picking
  // English silently did nothing until that unrelated button was clicked.
  async function handleLanguageChange(next: string) {
    setChangingLanguage(true)
    try {
      await updateProfile({ language: next })
    } catch (err) {
      pushToast({ title: 'Échec', description: isApiError(err) ? err.message : 'Réessayez.', tone: 'error' })
    } finally {
      setChangingLanguage(false)
    }
  }

  async function handleToggleNotifications() {
    try {
      await toggleSecurity('notificationsEnabled')
    } catch (err) {
      pushToast({ title: 'Échec', description: isApiError(err) ? err.message : 'Réessayez.', tone: 'error' })
    }
  }

  async function handleDeleteAccount(e: React.FormEvent) {
    e.preventDefault()
    if (!deletePassword) {
      setDeleteError('Entrez votre mot de passe pour confirmer.')
      return
    }
    setDeleteError('')
    setDeleting(true)
    try {
      await deleteAccount(deletePassword)
      navigate('/', { replace: true })
    } catch (err) {
      setDeleteError(isApiError(err) ? err.message : 'Impossible de supprimer le compte. Réessayez.')
    } finally {
      setDeleting(false)
    }
  }

  return (
    <>
      <Topbar title="Paramètres" subtitle="Gérez votre profil et vos préférences" />
      <PageContainer>
        <Card className="flex items-center gap-4 p-5 sm:p-6">
          <Avatar initials={user.initials} size="lg" tone="brand" />
          <div>
            <p className="text-base font-semibold text-slate-900">{user.name}</p>
            <p className="text-sm text-slate-400">{t(user.levelLabel)} · {user.accountNumber}</p>
          </div>
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">{t('Informations personnelles')}</p>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <Field label="Nom complet" value={name} onChange={setName} />
            <Field label="Téléphone" value={phone} onChange={setPhone} />
            <Field label="Email" value={email} onChange={setEmail} type="email" />
            <div>
              <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Langue')}</label>
              <select
                value={user.language}
                onChange={(e) => handleLanguageChange(e.target.value)}
                disabled={changingLanguage}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100 disabled:opacity-60"
              >
                {languages.map((l) => (
                  <option key={l.value} value={l.value} disabled={l.disabled}>
                    {l.label}
                  </option>
                ))}
              </select>
              <p className="mt-1.5 text-xs text-slate-400">
                {changingLanguage ? t('Application...') : t('Appliqué immédiatement à la sélection.')}
              </p>
            </div>
          </div>
          <Button className="mt-5" onClick={handleSave} disabled={saving}>
            {saving ? t('Enregistrement...') : t('Enregistrer les modifications')}
          </Button>
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">{t('Préférences')}</p>
          <div className="flex items-center justify-between py-2">
            <div>
              <p className="text-sm font-medium text-slate-800">{t('Notifications')}</p>
              <p className="text-xs text-slate-400">{t('Recevoir des alertes sur vos transactions')}</p>
            </div>
            <button
              onClick={handleToggleNotifications}
              className={`relative h-6 w-11 shrink-0 rounded-full transition-colors ${
                user.notificationsEnabled ? 'bg-brand-600' : 'bg-slate-200'
              }`}
            >
              <span
                className={`absolute top-0.5 h-5 w-5 rounded-full bg-white shadow transition-transform ${
                  user.notificationsEnabled ? 'translate-x-[22px]' : 'translate-x-0.5'
                }`}
              />
            </button>
          </div>
        </Card>

        <Card className="p-5 sm:p-6">
          <button
            onClick={() => navigate('/kyc')}
            className="flex w-full items-center gap-3 rounded-xl px-2 py-2.5 text-left hover:bg-slate-50"
          >
            <ShieldCheck className="h-[18px] w-[18px] text-slate-500" />
            <span className="text-sm font-medium text-slate-800">{t('KYC & sécurité du compte')}</span>
          </button>
          <button
            onClick={() => navigate('/portefeuille')}
            className="flex w-full items-center gap-3 rounded-xl px-2 py-2.5 text-left hover:bg-slate-50"
          >
            <Wallet2 className="h-[18px] w-[18px] text-slate-500" />
            <span className="text-sm font-medium text-slate-800">{t('Mon portefeuille')}</span>
          </button>
          <button
            onClick={() => {
              logout()
              navigate('/', { replace: true })
            }}
            className="flex w-full items-center gap-3 rounded-xl px-2 py-2.5 text-left text-rose-600 hover:bg-rose-50"
          >
            <LogOut className="h-[18px] w-[18px]" />
            <span className="text-sm font-medium">{t('Se déconnecter')}</span>
          </button>
        </Card>

        <Card className="border-rose-100 p-5 sm:p-6">
          <p className="mb-1 text-base font-semibold text-rose-700">{t('Zone dangereuse')}</p>
          <p className="mb-4 text-xs text-slate-500">
            {t('Supprime définitivement votre compte, votre solde, vos contacts, transactions et factures. Cette action est irréversible.')}
          </p>
          <Button variant="danger" icon={<Trash2 className="h-4 w-4" />} onClick={() => setDeleteOpen(true)}>
            {t('Supprimer mon compte')}
          </Button>
        </Card>
      </PageContainer>

      <Modal
        open={deleteOpen}
        onClose={() => {
          setDeleteOpen(false)
          setDeletePassword('')
          setDeleteError('')
        }}
        title="Supprimer votre compte"
      >
        <form onSubmit={handleDeleteAccount} className="space-y-4">
          <div className="flex items-start gap-2 rounded-xl bg-rose-50 px-3.5 py-2.5 text-xs font-medium text-rose-700">
            <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0" />
            {t('Cette action est définitive. Votre solde')} ({user.balance.toLocaleString('fr-FR')} FCFA), {t('vos contacts et tout votre historique seront effacés — impossible à annuler.')}
          </div>
          {deleteError && <p className="text-xs font-medium text-rose-500">{t(deleteError)}</p>}
          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
              {t('Confirmez votre mot de passe')}
            </label>
            <input
              type="password"
              value={deletePassword}
              onChange={(e) => {
                setDeletePassword(e.target.value)
                setDeleteError('')
              }}
              placeholder="••••••••"
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-rose-400 focus:ring-2 focus:ring-rose-100"
            />
          </div>
          <Button type="submit" variant="danger" fullWidth disabled={deleting}>
            {deleting ? t('Suppression...') : t('Supprimer définitivement mon compte')}
          </Button>
        </form>
      </Modal>
    </>
  )
}

function Field({
  label,
  value,
  onChange,
  type = 'text',
}: {
  label: string
  value: string
  onChange: (v: string) => void
  type?: string
}) {
  const t = useT()
  return (
    <div>
      <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t(label)}</label>
      <input
        type={type}
        value={value}
        onChange={(e) => onChange(e.target.value)}
        className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
      />
    </div>
  )
}
