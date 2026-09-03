import { useMemo, useState } from 'react'
import { Search } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import BalanceCard from '../components/dashboard/BalanceCard'
import TransactionRow from '../components/transactions/TransactionRow'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import type { TransactionKind } from '../types'

const filters: { key: 'all' | TransactionKind; label: string }[] = [
  { key: 'all', label: 'Tout' },
  { key: 'transfer_in', label: 'Reçus' },
  { key: 'transfer_out', label: 'Envoyés' },
  { key: 'recharge', label: 'Recharges' },
  { key: 'bill', label: 'Factures' },
  { key: 'withdrawal', label: 'Retraits' },
]

export default function WalletPage() {
  const t = useT()
  const transactions = useAppStore((s) => s.transactions)
  const [filter, setFilter] = useState<'all' | TransactionKind>('all')
  const [query, setQuery] = useState('')

  const filtered = useMemo(() => {
    return transactions.filter((t) => {
      const matchesFilter = filter === 'all' || t.kind === filter
      const matchesQuery = t.label.toLowerCase().includes(query.trim().toLowerCase())
      return matchesFilter && matchesQuery
    })
  }, [transactions, filter, query])

  return (
    <>
      <Topbar title="Mon portefeuille" subtitle="Solde, historique et suivi de vos opérations" />
      <PageContainer>
        <BalanceCard />

        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
            <p className="text-base font-semibold text-slate-900">{t('Historique des transactions')}</p>
            <div className="flex items-center gap-2 rounded-xl border border-slate-200 px-3 py-2">
              <Search className="h-4 w-4 text-slate-400" />
              <input
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={t('Rechercher une transaction...')}
                className="w-full text-sm outline-none placeholder:text-slate-400 sm:w-56"
              />
            </div>
          </div>

          <div className="mb-2 flex flex-wrap gap-2">
            {filters.map((f) => (
              <button
                key={f.key}
                onClick={() => setFilter(f.key)}
                className={`rounded-full px-3.5 py-1.5 text-xs font-semibold transition-colors ${
                  filter === f.key ? 'bg-brand-600 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                }`}
              >
                {t(f.label)}
              </button>
            ))}
          </div>

          <div className="divide-y divide-slate-100">
            {filtered.length === 0 && <p className="py-10 text-center text-sm text-slate-400">{t('Aucune transaction trouvée.')}</p>}
            {filtered.map((tx) => (
              <TransactionRow key={tx.id} tx={tx} />
            ))}
          </div>
        </Card>
      </PageContainer>
    </>
  )
}
