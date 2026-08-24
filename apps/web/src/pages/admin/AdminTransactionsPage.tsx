import { useMemo, useState } from 'react'
import { Search } from 'lucide-react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import { StatusBadge } from '../../components/ui/Badge'
import { useAdminStore } from '../../store/useAdminStore'
import { formatSigned } from '../../lib/format'
import type { TransactionStatus } from '../../types'

const statusFilters: { key: 'all' | TransactionStatus; label: string }[] = [
  { key: 'all', label: 'Toutes' },
  { key: 'Suspect', label: 'Suspectes' },
  { key: 'En cours', label: 'En cours' },
  { key: 'Validé', label: 'Validées' },
  { key: 'Payé', label: 'Payées' },
]

export default function AdminTransactionsPage() {
  const { openMobileNav } = useAdminUi()
  const transactions = useAdminStore((s) => s.transactions)
  const resolveTransaction = useAdminStore((s) => s.resolveTransaction)

  const [query, setQuery] = useState('')
  const [statusFilter, setStatusFilter] = useState<'all' | TransactionStatus>('all')

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase()
    return transactions.filter((t) => {
      const matchesQuery = !q || t.label.toLowerCase().includes(q) || t.ref.toLowerCase().includes(q)
      const matchesStatus = statusFilter === 'all' || t.status === statusFilter
      return matchesQuery && matchesStatus
    })
  }, [transactions, query, statusFilter])

  return (
    <>
      <AdminTopbar title="Transactions" subtitle="Suivi et modération de toutes les opérations" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
            <div className="flex items-center gap-2 rounded-xl border border-slate-200 px-3 py-2">
              <Search className="h-4 w-4 text-slate-400" />
              <input
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder="Rechercher une transaction, une référence..."
                className="w-full text-sm outline-none placeholder:text-slate-400 sm:w-80"
              />
            </div>
            <div className="flex flex-wrap gap-2">
              {statusFilters.map((f) => (
                <button
                  key={f.key}
                  onClick={() => setStatusFilter(f.key)}
                  className={`rounded-full px-3.5 py-1.5 text-xs font-semibold transition-colors ${
                    statusFilter === f.key ? 'bg-brand-600 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                  }`}
                >
                  {f.label}
                </button>
              ))}
            </div>
          </div>

          <div className="divide-y divide-slate-100">
            {filtered.length === 0 && <p className="py-10 text-center text-sm text-slate-400">Aucune transaction trouvée.</p>}
            {filtered.map((tx) => (
              <div key={tx.id} className="flex flex-col gap-2 py-3.5 sm:flex-row sm:items-center sm:justify-between">
                <div className="min-w-0">
                  <p className="truncate text-sm font-medium text-slate-900">{tx.label}</p>
                  <p className="truncate text-xs text-slate-400">
                    {tx.meta} · Réf. {tx.ref}
                  </p>
                </div>
                <div className="flex shrink-0 items-center gap-3">
                  <span className={`text-sm font-semibold ${tx.amount >= 0 ? 'text-emerald-600' : 'text-slate-900'}`}>
                    {formatSigned(tx.amount)}
                  </span>
                  <StatusBadge status={tx.status} />
                  {(tx.status === 'Suspect' || tx.status === 'En cours') && (
                    <button
                      onClick={() => resolveTransaction(tx.id)}
                      className="rounded-lg border border-slate-200 px-2.5 py-1 text-xs font-semibold text-slate-600 hover:bg-slate-50"
                    >
                      Résoudre
                    </button>
                  )}
                </div>
              </div>
            ))}
          </div>
        </Card>
      </PageContainer>
    </>
  )
}
