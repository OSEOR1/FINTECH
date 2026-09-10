import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Check, PiggyBank, Plus, Wallet } from 'lucide-react'
import Modal from '../ui/Modal'
import Button from '../ui/Button'
import CreateAccountModal from './CreateAccountModal'
import { formatCFA } from '../../lib/format'
import { useAppStore } from '../../store/useAppStore'
import { switchableAccounts, findActiveAccount } from '../../lib/accounts'
import { useT } from '../../i18n/I18nContext'

interface AccountSwitcherModalProps {
  open: boolean
  onClose: () => void
}

/** Lets the user pick which account the app acts as, and open a new one.
 * Jars are deliberately absent — they are envelopes inside an account, not
 * accounts you can *be*. They live on the Comptes & caisses page. Mirrors
 * the mobile account switcher sheet. */
export default function AccountSwitcherModal({ open, onClose }: AccountSwitcherModalProps) {
  const t = useT()
  const navigate = useNavigate()
  const accounts = useAppStore((s) => s.accounts)
  const activeAccountId = useAppStore((s) => s.activeAccountId)
  const setActiveAccount = useAppStore((s) => s.setActiveAccount)

  const [createOpen, setCreateOpen] = useState(false)

  const list = switchableAccounts(accounts)
  const active = findActiveAccount(accounts, activeAccountId)

  return (
    <>
      <Modal open={open} onClose={onClose} title="Vos comptes">
        <div className="space-y-2">
          {list.map((account) => {
            const selected = account.id === active?.id
            return (
              <button
                key={account.id}
                onClick={() => {
                  setActiveAccount(account.kind === 'main' ? null : account.id)
                  onClose()
                }}
                className={`flex w-full items-center gap-3 rounded-xl border p-3 text-left transition-colors ${
                  selected ? 'border-brand-400 bg-brand-50' : 'border-slate-200 hover:bg-slate-50'
                }`}
              >
                <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-brand-50 text-brand-600">
                  <Wallet className="h-[18px] w-[18px]" />
                </span>
                <span className="min-w-0 flex-1">
                  <span className="block truncate text-sm font-semibold text-slate-900">{account.label}</span>
                  <span className="block truncate text-xs text-slate-400">{account.accountNumber ?? '—'}</span>
                </span>
                <span className="shrink-0 text-right">
                  <span className="block text-sm font-semibold text-slate-900">{formatCFA(account.balance)}</span>
                  {selected && (
                    <span className="inline-flex items-center gap-1 text-[11px] font-semibold text-brand-600">
                      <Check className="h-3 w-3" />
                      {t('Actif')}
                    </span>
                  )}
                </span>
              </button>
            )
          })}
        </div>

        <Button
          fullWidth
          variant="secondary"
          className="mt-4"
          icon={<Plus className="h-4 w-4" />}
          onClick={() => setCreateOpen(true)}
        >
          {t('Ouvrir un compte secondaire')}
        </Button>
        <Button
          fullWidth
          variant="ghost"
          className="mt-2"
          icon={<PiggyBank className="h-4 w-4" />}
          onClick={() => {
            onClose()
            navigate('/comptes')
          }}
        >
          {t('Gérer mes comptes & caisses')}
        </Button>
      </Modal>

      <CreateAccountModal open={createOpen} onClose={() => setCreateOpen(false)} kind="sub" />
    </>
  )
}
