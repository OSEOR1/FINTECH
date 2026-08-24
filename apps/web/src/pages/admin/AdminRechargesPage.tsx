import { useMemo, useState } from 'react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import { StatusBadge } from '../../components/ui/Badge'
import { useAdminStore } from '../../store/useAdminStore'
import { formatSigned } from '../../lib/format'

export default function AdminRechargesPage() {
  const { openMobileNav } = useAdminUi()
  const transactions = useAdminStore((s) => s.transactions)
  const [tab, setTab] = useState<'recharge' | 'withdrawal'>('recharge')

  const filtered = useMemo(() => transactions.filter((t) => t.kind === tab), [transactions, tab])
  const total = useMemo(() => filtered.reduce((sum, t) => sum + Math.abs(t.amount), 0), [filtered])

  return (
    <>
      <AdminTopbar title="Recharges / Retraits" subtitle="Mouvements mobile money et retraits des utilisateurs" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex gap-2">
              <button
                onClick={() => setTab('recharge')}
                className={`rounded-full px-4 py-1.5 text-sm font-semibold transition-colors ${
                  tab === 'recharge' ? 'bg-brand-600 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                }`}
              >
                Recharges
              </button>
              <button
                onClick={() => setTab('withdrawal')}
                className={`rounded-full px-4 py-1.5 text-sm font-semibold transition-colors ${
                  tab === 'withdrawal' ? 'bg-brand-600 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                }`}
              >
                Retraits
              </button>
            </div>
            <p className="text-sm text-slate-500">
              Total : <span className="font-semibold text-slate-900">{formatSigned(total)} FCFA</span>
            </p>
          </div>

          <div className="divide-y divide-slate-100">
            {filtered.length === 0 && <p className="py-10 text-center text-sm text-slate-400">Aucune opération pour le moment.</p>}
            {filtered.map((tx) => (
              <div key={tx.id} className="flex items-center justify-between py-3.5">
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
                </div>
              </div>
            ))}
          </div>
        </Card>
      </PageContainer>
    </>
  )
}
