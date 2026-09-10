import { useMemo, useState } from 'react'
import { AlertTriangle, ArrowDownToLine, ArrowUpFromLine, Check, PiggyBank, Plus, Wallet } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Modal from '../components/ui/Modal'
import CreateAccountModal from '../components/accounts/CreateAccountModal'
import MoveMoneyModal from '../components/accounts/MoveMoneyModal'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { isApiError } from '../auth/AuthContext'
import { formatCFA } from '../lib/format'
import { findActiveAccount, jarAccounts, jarGoalReached, jarProgress, mainAccount, switchableAccounts } from '../lib/accounts'
import type { Account } from '../types'

type MoveTarget = { jar: Account; direction: 'in' | 'out' }

export default function AccountsPage() {
  const t = useT()
  const accounts = useAppStore((s) => s.accounts)
  const activeAccountId = useAppStore((s) => s.activeAccountId)
  const setActiveAccount = useAppStore((s) => s.setActiveAccount)

  const [createKind, setCreateKind] = useState<'sub' | 'jar' | null>(null)
  const [renaming, setRenaming] = useState<Account | null>(null)
  const [closing, setClosing] = useState<Account | null>(null)
  const [move, setMove] = useState<MoveTarget | null>(null)

  const main = mainAccount(accounts)
  const switchable = useMemo(() => switchableAccounts(accounts), [accounts])
  const jars = useMemo(() => jarAccounts(accounts), [accounts])
  const active = findActiveAccount(accounts, activeAccountId)

  return (
    <>
      <Topbar title="Comptes & caisses" subtitle="Séparez votre argent en comptes et en caisses d'épargne" />
      <PageContainer>
        {/* --- Comptes --- */}
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <Wallet className="h-5 w-5 text-brand-600" />
              <p className="text-base font-semibold text-slate-900">{t('Mes comptes')} ({switchable.length})</p>
            </div>
            <Button
              onClick={() => setCreateKind('sub')}
              variant="secondary"
              className="!px-3.5 !py-2 text-xs"
              icon={<Plus className="h-4 w-4" />}
            >
              {t('Ouvrir un compte')}
            </Button>
          </div>

          <div className="space-y-3">
            {switchable.map((account) => {
              const isActive = account.id === active?.id
              return (
                <div key={account.id} className="rounded-xl border border-slate-200 p-4">
                  <div className="flex items-start gap-3">
                    <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-brand-50 text-brand-600">
                      <Wallet className="h-[18px] w-[18px]" />
                    </span>
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-2">
                        <p className="truncate text-sm font-semibold text-slate-900">{account.label}</p>
                        {isActive && (
                          <span className="inline-flex items-center gap-1 rounded-full bg-brand-50 px-2 py-0.5 text-[11px] font-semibold text-brand-700">
                            <Check className="h-3 w-3" />
                            {t('Actif')}
                          </span>
                        )}
                        {account.kind === 'main' && (
                          <span className="rounded-full bg-slate-100 px-2 py-0.5 text-[11px] font-medium text-slate-500">
                            {t('Principal')}
                          </span>
                        )}
                      </div>
                      <p className="mt-0.5 truncate text-xs text-slate-400">{account.accountNumber ?? '—'}</p>
                    </div>
                    <p className="shrink-0 text-sm font-bold text-slate-900">{formatCFA(account.balance)}</p>
                  </div>

                  <div className="mt-3 flex flex-wrap gap-2">
                    {!isActive && (
                      <RowAction onClick={() => setActiveAccount(account.kind === 'main' ? null : account.id)}>
                        {t('Définir comme actif')}
                      </RowAction>
                    )}
                    {account.kind !== 'main' && (
                      <>
                        <RowAction onClick={() => setRenaming(account)}>{t('Renommer')}</RowAction>
                        <RowAction danger onClick={() => setClosing(account)}>
                          {t('Clôturer')}
                        </RowAction>
                      </>
                    )}
                  </div>
                </div>
              )
            })}
          </div>
        </Card>

        {/* --- Caisses --- */}
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <PiggyBank className="h-5 w-5 text-emerald-600" />
              <p className="text-base font-semibold text-slate-900">{t('Mes caisses')} ({jars.length})</p>
            </div>
            <Button
              onClick={() => setCreateKind('jar')}
              variant="secondary"
              className="!px-3.5 !py-2 text-xs"
              icon={<Plus className="h-4 w-4" />}
            >
              {t('Nouvelle caisse')}
            </Button>
          </div>

          {jars.length === 0 ? (
            <div className="rounded-xl border border-dashed border-slate-200 px-4 py-8 text-center">
              <PiggyBank className="mx-auto h-8 w-8 text-slate-300" />
              <p className="mt-3 text-sm font-semibold text-slate-700">{t('Aucune caisse pour le moment')}</p>
              <p className="mx-auto mt-1 max-w-sm text-xs text-slate-500">
                {t("Une caisse met de l'argent de côté pour un but précis — le loyer, la scolarité, un voyage — sans le sortir de votre compte.")}
              </p>
            </div>
          ) : (
            <div className="space-y-3">
              {jars.map((jar) => {
                const progress = jarProgress(jar)
                const reached = jarGoalReached(jar)
                return (
                  <div key={jar.id} className="rounded-xl border border-slate-200 p-4">
                    <div className="flex items-start gap-3">
                      <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-emerald-50 text-emerald-600">
                        <PiggyBank className="h-[18px] w-[18px]" />
                      </span>
                      <div className="min-w-0 flex-1">
                        <p className="truncate text-sm font-semibold text-slate-900">{jar.label}</p>
                        <p className="mt-0.5 truncate text-xs text-slate-400">
                          {jar.targetAmount == null
                            ? t('Sans objectif')
                            : `${t('Objectif')} ${formatCFA(jar.targetAmount)}`}
                        </p>
                      </div>
                      <p className="shrink-0 text-sm font-bold text-slate-900">{formatCFA(jar.balance)}</p>
                    </div>

                    {progress != null && (
                      <div className="mt-3">
                        <div className="h-1.5 overflow-hidden rounded-full bg-slate-100">
                          <div
                            className={`h-full rounded-full ${reached ? 'bg-emerald-500' : 'bg-brand-600'}`}
                            style={{ width: `${Math.round(progress * 100)}%` }}
                          />
                        </div>
                        <p className={`mt-1.5 text-[11px] font-medium ${reached ? 'text-emerald-600' : 'text-slate-500'}`}>
                          {reached
                            ? t('Objectif atteint 🎉')
                            : `${Math.round(progress * 100)} % — ${t('il reste')} ${formatCFA(jar.targetAmount! - jar.balance)}`}
                        </p>
                      </div>
                    )}

                    <div className="mt-3 flex flex-wrap gap-2">
                      <RowAction icon={<ArrowDownToLine className="h-3.5 w-3.5" />} onClick={() => setMove({ jar, direction: 'in' })}>
                        {t('Alimenter')}
                      </RowAction>
                      <RowAction
                        icon={<ArrowUpFromLine className="h-3.5 w-3.5" />}
                        disabled={jar.balance <= 0}
                        onClick={() => setMove({ jar, direction: 'out' })}
                      >
                        {t('Retirer')}
                      </RowAction>
                      <RowAction onClick={() => setRenaming(jar)}>{t('Renommer')}</RowAction>
                      <RowAction danger onClick={() => setClosing(jar)}>
                        {t('Clôturer')}
                      </RowAction>
                    </div>
                  </div>
                )
              })}
            </div>
          )}
        </Card>
      </PageContainer>

      <CreateAccountModal open={createKind !== null} onClose={() => setCreateKind(null)} kind={createKind ?? 'sub'} />

      {renaming && <RenameModal account={renaming} onClose={() => setRenaming(null)} />}
      {closing && <CloseModal account={closing} onClose={() => setClosing(null)} />}
      {move && main && (
        <MoveMoneyModal
          open
          onClose={() => setMove(null)}
          title={
            move.direction === 'in'
              ? `${t('Alimenter')} « ${move.jar.label} »`
              : `${t('Retirer de')} « ${move.jar.label} »`
          }
          fromAccountId={move.direction === 'in' ? main.id : move.jar.id}
          toAccountId={move.direction === 'in' ? move.jar.id : main.id}
          fromLabel={move.direction === 'in' ? main.label : move.jar.label}
          toLabel={move.direction === 'in' ? move.jar.label : main.label}
          available={move.direction === 'in' ? main.balance : move.jar.balance}
        />
      )}
    </>
  )
}

function RowAction({
  children,
  onClick,
  danger,
  disabled,
  icon,
}: {
  children: React.ReactNode
  onClick: () => void
  danger?: boolean
  disabled?: boolean
  icon?: React.ReactNode
}) {
  return (
    <button
      onClick={onClick}
      disabled={disabled}
      className={`inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1.5 text-xs font-semibold transition-colors disabled:cursor-not-allowed disabled:opacity-40 ${
        danger
          ? 'border-rose-200 text-rose-600 hover:bg-rose-50'
          : 'border-slate-200 text-slate-600 hover:bg-slate-50'
      }`}
    >
      {icon}
      {children}
    </button>
  )
}

function RenameModal({ account, onClose }: { account: Account; onClose: () => void }) {
  const t = useT()
  const renameAccount = useAppStore((s) => s.renameAccount)
  const [label, setLabel] = useState(account.label)
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  async function handleSubmit() {
    const trimmed = label.trim()
    if (!trimmed || submitting) return
    setSubmitting(true)
    try {
      await renameAccount(account.id, trimmed)
      onClose()
    } catch (err) {
      setError(isApiError(err) ? err.message : 'Modification impossible pour le moment.')
      setSubmitting(false)
    }
  }

  return (
    <Modal open onClose={onClose} title={account.kind === 'jar' ? 'Renommer la caisse' : 'Renommer le compte'}>
      <input
        value={label}
        onChange={(e) => {
          setLabel(e.target.value)
          setError('')
        }}
        autoFocus
        maxLength={40}
        className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
      />
      {error && <p className="mt-2 text-xs font-medium text-rose-500">{t(error)}</p>}
      <Button fullWidth className="mt-4" onClick={handleSubmit} disabled={submitting || !label.trim()}>
        {submitting ? t('Un instant...') : t('Enregistrer')}
      </Button>
    </Modal>
  )
}

function CloseModal({ account, onClose }: { account: Account; onClose: () => void }) {
  const t = useT()
  const closeAccount = useAppStore((s) => s.closeAccount)
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  async function handleSubmit() {
    if (submitting) return
    setSubmitting(true)
    try {
      await closeAccount(account.id)
      onClose()
    } catch (err) {
      setError(isApiError(err) ? err.message : 'Clôture impossible pour le moment.')
      setSubmitting(false)
    }
  }

  return (
    <Modal open onClose={onClose} title={account.kind === 'jar' ? 'Clôturer cette caisse ?' : 'Clôturer ce compte ?'}>
      <div className="flex items-start gap-2 rounded-xl bg-amber-50 px-3.5 py-3 text-xs font-medium text-amber-800">
        <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0" />
        {account.balance > 0
          ? `${t('Le solde restant')} (${formatCFA(account.balance)}) ${t('sera reversé sur votre compte principal.')}`
          : t('Elle sera retirée de votre liste. Son historique reste consultable.')}
      </div>
      {error && <p className="mt-2 text-xs font-medium text-rose-500">{t(error)}</p>}
      <Button fullWidth variant="danger" className="mt-4" onClick={handleSubmit} disabled={submitting}>
        {submitting ? t('Un instant...') : t('Clôturer')}
      </Button>
    </Modal>
  )
}
