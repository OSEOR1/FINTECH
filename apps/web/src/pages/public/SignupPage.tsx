import { useState } from 'react'
import { Link, useLocation, useNavigate } from 'react-router-dom'
import { Eye, EyeOff, Wallet2 } from 'lucide-react'
import { isApiError, useAuth } from '../../auth/AuthContext'
import GradientMesh from './components/GradientMesh'
import PublicNav from './components/PublicNav'
import type { LandingMode } from './landing/types'

export default function SignupPage() {
  const { register } = useAuth()
  const navigate = useNavigate()
  const location = useLocation()
  const initialMode = (location.state as { accountType?: LandingMode } | null)?.accountType

  const [accountType, setAccountType] = useState<LandingMode>(initialMode === 'business' ? 'business' : 'personal')
  const [name, setName] = useState('')
  const [companyName, setCompanyName] = useState('')
  const [phone, setPhone] = useState('')
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [confirmPassword, setConfirmPassword] = useState('')
  const [showPassword, setShowPassword] = useState(false)
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  const isBusiness = accountType === 'business'

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    setError('')

    if (isBusiness && !companyName.trim()) {
      setError("Le nom de l'entreprise est requis.")
      return
    }
    if (password !== confirmPassword) {
      setError('Les mots de passe ne correspondent pas.')
      return
    }
    if (password.length < 8) {
      setError('Le mot de passe doit contenir au moins 8 caractères.')
      return
    }

    setSubmitting(true)
    try {
      await register({
        name: name.trim(),
        phone: phone.trim(),
        email: email.trim(),
        password,
        accountType,
        companyName: isBusiness ? companyName.trim() : undefined,
      })
      navigate('/dashboard', { replace: true })
    } catch (err) {
      setError(isApiError(err) ? err.message : 'Impossible de créer le compte. Réessayez.')
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <div className="relative flex min-h-screen flex-col overflow-hidden bg-slate-50">
      <GradientMesh variant="light" />
      <PublicNav />
      <div className="relative flex flex-1 items-center justify-center px-5 py-12">
        <div className="w-full max-w-md">
          <div className="mb-8 text-center">
            <div className="mx-auto mb-4 flex h-11 w-11 items-center justify-center rounded-xl bg-brand-600 text-white">
              <Wallet2 className="h-5 w-5" />
            </div>
            <h1 className="text-2xl font-bold text-slate-900">Créez votre compte</h1>
            <p className="mt-1.5 text-sm text-slate-500">Gratuit, en moins de 2 minutes</p>
          </div>

          <form onSubmit={handleSubmit} className="rounded-2xl border border-slate-100 bg-white/90 p-7 shadow-xl shadow-slate-200/50 backdrop-blur-sm">
            {error && (
              <div className="mb-4 rounded-xl bg-rose-50 px-4 py-3 text-sm font-medium text-rose-600">{error}</div>
            )}

            <div className="mb-5 flex items-center gap-0.5 rounded-full bg-slate-100 p-1">
              <button
                type="button"
                onClick={() => setAccountType('personal')}
                className={`flex-1 rounded-full px-3.5 py-2 text-xs font-semibold transition-colors ${
                  accountType === 'personal' ? 'bg-white text-slate-900 shadow-sm' : 'text-slate-500'
                }`}
              >
                Particulier
              </button>
              <button
                type="button"
                onClick={() => setAccountType('business')}
                className={`flex-1 rounded-full px-3.5 py-2 text-xs font-semibold transition-colors ${
                  accountType === 'business' ? 'bg-white text-slate-900 shadow-sm' : 'text-slate-500'
                }`}
              >
                Entreprise
              </button>
            </div>

            <div className="space-y-4">
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  {isBusiness ? 'Nom du responsable' : 'Nom complet'}
                </label>
                <input
                  required
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="ex. Afi Koami"
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                />
              </div>
              {isBusiness && (
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                    Nom de l'entreprise
                  </label>
                  <input
                    required
                    value={companyName}
                    onChange={(e) => setCompanyName(e.target.value)}
                    placeholder="ex. Boutique Adjo Sarl"
                    className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                  />
                </div>
              )}
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  Téléphone
                </label>
                <input
                  required
                  value={phone}
                  onChange={(e) => setPhone(e.target.value)}
                  placeholder="+228 90 12 34 56"
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                />
              </div>
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">Email</label>
                <input
                  type="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="vous@exemple.com"
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                />
              </div>
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  Mot de passe
                </label>
                <div className="relative">
                  <input
                    type={showPassword ? 'text' : 'password'}
                    required
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder="8 caractères minimum"
                    className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 pr-11 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword((v) => !v)}
                    className="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600"
                  >
                    {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                  </button>
                </div>
              </div>
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
                  Confirmer le mot de passe
                </label>
                <input
                  type={showPassword ? 'text' : 'password'}
                  required
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                  placeholder="••••••••"
                  className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
                />
              </div>
            </div>

            <button
              type="submit"
              disabled={submitting}
              className="mt-6 w-full rounded-xl bg-brand-600 py-3 text-sm font-semibold text-white transition-all duration-200 hover:-translate-y-0.5 hover:bg-brand-700 hover:shadow-lg hover:shadow-brand-600/25 disabled:translate-y-0 disabled:bg-brand-300 disabled:shadow-none"
            >
              {submitting ? 'Création du compte...' : 'Créer mon compte'}
            </button>
            <p className="mt-3 text-center text-xs text-slate-400">
              En créant un compte, vous acceptez nos conditions d'utilisation et notre politique de confidentialité.
            </p>
          </form>

          <p className="mt-6 text-center text-sm text-slate-500">
            Déjà un compte ?{' '}
            <Link to="/connexion" className="font-semibold text-brand-600 hover:text-brand-700">
              Se connecter
            </Link>
          </p>
        </div>
      </div>
    </div>
  )
}
