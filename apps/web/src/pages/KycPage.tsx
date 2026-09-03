import { ShieldCheck } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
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
  const pushToast = useAppStore((s) => s.pushToast)

  async function handleToggle(key: 'pinEnabled' | 'twoFaEnabled') {
    try {
      await toggleSecurity(key)
    } catch (err) {
      pushToast({ title: 'Échec', description: isApiError(err) ? err.message : 'Réessayez.', tone: 'error' })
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
                <p className="text-xs text-slate-400">{t('Requis pour valider vos transactions')}</p>
              </div>
              <ToggleSwitch checked={user.pinEnabled} onChange={() => handleToggle('pinEnabled')} />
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
