import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { LogOut, ShieldCheck, Wallet2 } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Avatar from '../components/ui/Avatar'
import { useAppStore } from '../store/useAppStore'
import { isApiError, useAuth } from '../auth/AuthContext'

const languages = ['Français', 'English', 'Ewé']

export default function SettingsPage() {
  const navigate = useNavigate()
  const { logout } = useAuth()
  const user = useAppStore((s) => s.user)
  const updateProfile = useAppStore((s) => s.updateProfile)
  const toggleSecurity = useAppStore((s) => s.toggleSecurity)
  const pushToast = useAppStore((s) => s.pushToast)

  const [name, setName] = useState(user.name)
  const [email, setEmail] = useState(user.email)
  const [phone, setPhone] = useState(user.phone)
  const [language, setLanguage] = useState(user.language)
  const [saving, setSaving] = useState(false)

  async function handleSave() {
    setSaving(true)
    try {
      await updateProfile({ name, email, phone, language })
    } catch (err) {
      pushToast({ title: 'Échec de la mise à jour', description: isApiError(err) ? err.message : 'Réessayez.', tone: 'error' })
    } finally {
      setSaving(false)
    }
  }

  async function handleToggleNotifications() {
    try {
      await toggleSecurity('notificationsEnabled')
    } catch (err) {
      pushToast({ title: 'Échec', description: isApiError(err) ? err.message : 'Réessayez.', tone: 'error' })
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
            <p className="text-sm text-slate-400">{user.levelLabel} · {user.accountNumber}</p>
          </div>
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">Informations personnelles</p>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <Field label="Nom complet" value={name} onChange={setName} />
            <Field label="Téléphone" value={phone} onChange={setPhone} />
            <Field label="Email" value={email} onChange={setEmail} type="email" />
            <div>
              <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">Langue</label>
              <select
                value={language}
                onChange={(e) => setLanguage(e.target.value)}
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
              >
                {languages.map((l) => (
                  <option key={l} value={l}>
                    {l}
                  </option>
                ))}
              </select>
            </div>
          </div>
          <Button className="mt-5" onClick={handleSave} disabled={saving}>
            {saving ? 'Enregistrement...' : 'Enregistrer les modifications'}
          </Button>
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">Préférences</p>
          <div className="flex items-center justify-between py-2">
            <div>
              <p className="text-sm font-medium text-slate-800">Notifications</p>
              <p className="text-xs text-slate-400">Recevoir des alertes sur vos transactions</p>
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
            <span className="text-sm font-medium text-slate-800">KYC & sécurité du compte</span>
          </button>
          <button
            onClick={() => navigate('/portefeuille')}
            className="flex w-full items-center gap-3 rounded-xl px-2 py-2.5 text-left hover:bg-slate-50"
          >
            <Wallet2 className="h-[18px] w-[18px] text-slate-500" />
            <span className="text-sm font-medium text-slate-800">Mon portefeuille</span>
          </button>
          <button
            onClick={() => {
              logout()
              navigate('/', { replace: true })
            }}
            className="flex w-full items-center gap-3 rounded-xl px-2 py-2.5 text-left text-rose-600 hover:bg-rose-50"
          >
            <LogOut className="h-[18px] w-[18px]" />
            <span className="text-sm font-medium">Se déconnecter</span>
          </button>
        </Card>
      </PageContainer>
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
  return (
    <div>
      <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{label}</label>
      <input
        type={type}
        value={value}
        onChange={(e) => onChange(e.target.value)}
        className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
      />
    </div>
  )
}
