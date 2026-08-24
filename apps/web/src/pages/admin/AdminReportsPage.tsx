import { useMemo } from 'react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import VolumeChart from '../../components/admin/VolumeChart'
import { useAdminStore } from '../../store/useAdminStore'
import { formatCFA, formatCompact } from '../../lib/format'
import type { AdminTransactionKind } from '../../adminTypes'

const kindLabels: Record<AdminTransactionKind, string> = {
  recharge: 'Recharges',
  transfer: 'Transferts P2P',
  bill: 'Factures',
  withdrawal: 'Retraits',
}

export default function AdminReportsPage() {
  const { openMobileNav } = useAdminUi()
  const transactions = useAdminStore((s) => s.transactions)
  const dailyVolume = useAdminStore((s) => s.dailyVolume)
  const users = useAdminStore((s) => s.users)

  const monthlyVolume = useMemo(() => dailyVolume.reduce((sum, d) => sum + d.amount, 0), [dailyVolume])
  const avgDaily = Math.round(monthlyVolume / dailyVolume.length)

  const byKind = useMemo(() => {
    const totals: Record<AdminTransactionKind, number> = { recharge: 0, transfer: 0, bill: 0, withdrawal: 0 }
    transactions.forEach((t) => {
      totals[t.kind] += Math.abs(t.amount)
    })
    const grandTotal = Object.values(totals).reduce((s, v) => s + v, 0) || 1
    return (Object.keys(totals) as AdminTransactionKind[]).map((k) => ({
      kind: k,
      amount: totals[k],
      pct: Math.round((totals[k] / grandTotal) * 100),
    }))
  }, [transactions])

  const kycBreakdown = useMemo(() => {
    const l1 = users.filter((u) => u.kycLevel === 1).length
    const l2 = users.filter((u) => u.kycLevel === 2).length
    const l3 = users.filter((u) => u.kycLevel === 3).length
    return [
      { label: 'Niveau 1 — Basique', count: l1 },
      { label: 'Niveau 2 — Intermédiaire', count: l2 },
      { label: 'Niveau 3 — Avancé', count: l3 },
    ]
  }, [users])

  return (
    <>
      <AdminTopbar title="Rapports & statistiques" subtitle="Analyse détaillée de l'activité de la plateforme" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <Card className="p-5">
            <p className="text-sm text-slate-500">Volume total (juin)</p>
            <p className="mt-1 text-2xl font-bold text-slate-900">{formatCompact(monthlyVolume)} FCFA</p>
          </Card>
          <Card className="p-5">
            <p className="text-sm text-slate-500">Moyenne journalière</p>
            <p className="mt-1 text-2xl font-bold text-slate-900">{formatCompact(avgDaily)} FCFA</p>
          </Card>
          <Card className="p-5">
            <p className="text-sm text-slate-500">Utilisateurs enregistrés</p>
            <p className="mt-1 text-2xl font-bold text-slate-900">{users.length}</p>
          </Card>
        </div>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">Volume journalier — juin 2026</p>
          <VolumeChart data={dailyVolume} highlightDay={9} />
        </Card>

        <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
          <Card className="p-5 sm:p-6">
            <p className="mb-4 text-base font-semibold text-slate-900">Répartition par type d'opération</p>
            <div className="space-y-4">
              {byKind.map((row) => (
                <div key={row.kind}>
                  <div className="mb-1.5 flex items-center justify-between text-sm">
                    <span className="font-medium text-slate-700">{kindLabels[row.kind]}</span>
                    <span className="text-slate-500">{formatCFA(row.amount)}</span>
                  </div>
                  <div className="h-2 w-full overflow-hidden rounded-full bg-slate-100">
                    <div className="h-full rounded-full bg-brand-600" style={{ width: `${row.pct}%` }} />
                  </div>
                </div>
              ))}
            </div>
          </Card>

          <Card className="p-5 sm:p-6">
            <p className="mb-4 text-base font-semibold text-slate-900">Répartition des niveaux KYC</p>
            <div className="space-y-3">
              {kycBreakdown.map((row) => (
                <div key={row.label} className="flex items-center justify-between rounded-xl bg-slate-50 px-4 py-3">
                  <span className="text-sm font-medium text-slate-700">{row.label}</span>
                  <span className="text-sm font-bold text-slate-900">{row.count}</span>
                </div>
              ))}
            </div>
          </Card>
        </div>
      </PageContainer>
    </>
  )
}
