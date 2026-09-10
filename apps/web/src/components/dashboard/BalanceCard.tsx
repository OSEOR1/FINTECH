import { useState } from 'react'
import { ChevronsUpDown, Eye, EyeOff, ShieldCheck } from 'lucide-react'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'
import { formatAmount, formatCFA } from '../../lib/format'
import { findActiveAccount, spendableBalance, switchableAccounts, totalJarBalance } from '../../lib/accounts'
import AccountSwitcherModal from '../accounts/AccountSwitcherModal'

export default function BalanceCard() {
  const t = useT()
  const user = useAppStore((s) => s.user)
  const accounts = useAppStore((s) => s.accounts)
  const activeAccountId = useAppStore((s) => s.activeAccountId)
  const [hidden, setHidden] = useState(false)
  const [switcherOpen, setSwitcherOpen] = useState(false)

  const active = findActiveAccount(accounts, activeAccountId)
  const balance = spendableBalance(accounts, activeAccountId, user.balance)
  const jarTotal = totalJarBalance(accounts)
  // Only worth offering the switcher once there's more than one account.
  const canSwitch = switchableAccounts(accounts).length > 1
  const isSubAccount = !!active && active.kind !== 'main'
  const accountNumber = active?.accountNumber ?? user.accountNumber

  return (
    <div className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-brand-600 via-brand-700 to-brand-900 p-6 text-white sm:p-8">
      <div className="pointer-events-none absolute -right-10 -top-16 h-56 w-56 rounded-full bg-white/5" />
      <div className="pointer-events-none absolute -bottom-14 right-16 h-40 w-40 rounded-full bg-white/5" />

      <div className="relative flex items-start justify-between">
        <button
          onClick={() => canSwitch && setSwitcherOpen(true)}
          disabled={!canSwitch}
          className={`group flex items-center gap-1.5 text-sm text-white/70 ${canSwitch ? 'hover:text-white' : 'cursor-default'}`}
        >
          {isSubAccount ? active!.label : t('Solde disponible')}
          {canSwitch && <ChevronsUpDown className="h-3.5 w-3.5 opacity-70 group-hover:opacity-100" />}
        </button>
        <button onClick={() => setHidden((v) => !v)} className="text-white/70 hover:text-white">
          {hidden ? <EyeOff className="h-[18px] w-[18px]" /> : <Eye className="h-[18px] w-[18px]" />}
        </button>
      </div>

      <div className="relative mt-2 flex items-baseline gap-2">
        <span className="text-4xl font-bold tracking-tight sm:text-5xl">
          {hidden ? '••• •••' : formatAmount(balance)}
        </span>
        <span className="text-lg font-medium text-white/70">FCFA</span>
        {!hidden && jarTotal > 0 && (
          <span className="text-sm font-medium text-white/50">
            · {formatCFA(jarTotal)} {t('en caisse')}
          </span>
        )}
      </div>

      <p className="relative mt-3 text-sm text-white/60">
        {t('N°')} {accountNumber}
        {user.accountType === 'business' && user.companyName ? ` · ${user.companyName}` : ''}
      </p>

      <div className="relative mt-5 inline-flex items-center gap-2 rounded-full bg-white/15 px-4 py-2 text-sm font-medium backdrop-blur-sm">
        <ShieldCheck className="h-4 w-4" />
        {t('Compte vérifié')} — {t(user.levelLabel)}
      </div>

      <AccountSwitcherModal open={switcherOpen} onClose={() => setSwitcherOpen(false)} />
    </div>
  )
}
