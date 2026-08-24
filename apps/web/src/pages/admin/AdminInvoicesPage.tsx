import { useMemo, useState } from 'react'
import { Search } from 'lucide-react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import { StatusBadge } from '../../components/ui/Badge'
import { useAdminStore } from '../../store/useAdminStore'
import { formatCFA } from '../../lib/format'

export default function AdminInvoicesPage() {
  const { openMobileNav } = useAdminUi()
  const transactions = useAdminStore((s) => s.transactions)
  const [query, setQuery] = useState('')

  const bills = useMemo(() => transactions.filter((t) => t.kind === 'bill'), [transactions])
  const filtered = useMemo(
    () => bills.filter((b) => b.label.toLowerCase().includes(query.trim().toLowerCase())),
    [bills, query],
  )
  const total = useMemo(() => bills.reduce((sum, b) => sum + Math.abs(b.amount), 0), [bills])

  return (
    <>
      <AdminTopbar title="Paiements factures" subtitle="Suivi des factures réglées via la plateforme" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Card className="p-5">
            <p className="text-sm text-slate-500">Total facturé (juin)</p>
            <p className="mt-1 text-2xl font-bold text-slate-900">{formatCFA(total)}</p>
          </Card>
          <Card className="p-5">
            <p className="text-sm text-slate-500">Factures traitées</p>
            <p className="mt-1 text-2xl font-bold text-slate-900">{bills.length}</p>
          </Card>
        </div>

        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center gap-2 rounded-xl border border-slate-200 px-3 py-2">
            <Search className="h-4 w-4 text-slate-400" />
            <input
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Rechercher par fournisseur..."
              className="w-full text-sm outline-none placeholder:text-slate-400"
            />
          </div>
          <div className="divide-y divide-slate-100">
            {filtered.length === 0 && <p className="py-10 text-center text-sm text-slate-400">Aucune facture trouvée.</p>}
            {filtered.map((tx) => (
              <div key={tx.id} className="flex items-center justify-between py-3.5">
                <div className="min-w-0">
                  <p className="truncate text-sm font-medium text-slate-900">{tx.label}</p>
                  <p className="truncate text-xs text-slate-400">
                    {tx.meta} · Réf. {tx.ref}
                  </p>
                </div>
                <div className="flex shrink-0 items-center gap-3">
                  <span className="text-sm font-semibold text-slate-900">{formatCFA(tx.amount)}</span>
                  <StatusBadge status={tx.status} />
                </div>
              </div>
            ))}
          </div>
        </Card>
      </PageContainer>
    </>
  )
}
