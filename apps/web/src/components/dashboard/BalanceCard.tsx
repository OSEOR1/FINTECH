import { useState } from 'react'
import { Eye, EyeOff, ShieldCheck } from 'lucide-react'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'
import { formatAmount } from '../../lib/format'

export default function BalanceCard() {
  const t = useT()
  const user = useAppStore((s) => s.user)
  const [hidden, setHidden] = useState(false)

  return (
    <div className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-brand-600 via-brand-700 to-brand-900 p-6 text-white sm:p-8">
      <div className="pointer-events-none absolute -right-10 -top-16 h-56 w-56 rounded-full bg-white/5" />
      <div className="pointer-events-none absolute -bottom-14 right-16 h-40 w-40 rounded-full bg-white/5" />

      <div className="relative flex items-start justify-between">
        <p className="text-sm text-white/70">{t('Solde disponible')}</p>
        <button onClick={() => setHidden((v) => !v)} className="text-white/70 hover:text-white">
          {hidden ? <EyeOff className="h-[18px] w-[18px]" /> : <Eye className="h-[18px] w-[18px]" />}
        </button>
      </div>

      <div className="relative mt-2 flex items-baseline gap-2">
        <span className="text-4xl font-bold tracking-tight sm:text-5xl">
          {hidden ? '••• •••' : formatAmount(user.balance)}
        </span>
        <span className="text-lg font-medium text-white/70">FCFA</span>
      </div>

      <p className="relative mt-3 text-sm text-white/60">
        {t('N°')} {user.accountNumber}
        {user.accountType === 'business' && user.companyName ? ` · ${user.companyName}` : ''}
      </p>

      <div className="relative mt-5 inline-flex items-center gap-2 rounded-full bg-white/15 px-4 py-2 text-sm font-medium backdrop-blur-sm">
        <ShieldCheck className="h-4 w-4" />
        {t('Compte vérifié')} — {t(user.levelLabel)}
      </div>
    </div>
  )
}
