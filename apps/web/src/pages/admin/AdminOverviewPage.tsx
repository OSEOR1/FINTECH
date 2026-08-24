import { useMemo } from 'react'
import { Users, ArrowLeftRight, Clock, AlertTriangle, ArrowUpRight, ArrowDownLeft, Zap, Send } from 'lucide-react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import Button from '../../components/ui/Button'
import Avatar from '../../components/ui/Avatar'
import { StatusBadge } from '../../components/ui/Badge'
import VolumeChart from '../../components/admin/VolumeChart'
import { useAdminStore } from '../../store/useAdminStore'
import { formatCompact, formatSigned } from '../../lib/format'
import type { AdminTransactionKind } from '../../adminTypes'

const kindIcon: Record<AdminTransactionKind, typeof Send> = {
  recharge: ArrowDownLeft,
  withdrawal: ArrowUpRight,
  transfer: Send,
  bill: Zap,
}

export default function AdminOverviewPage() {
  const { openMobileNav } = useAdminUi()
  const users = useAdminStore((s) => s.users)
  const transactions = useAdminStore((s) => s.transactions)
  const kycQueue = useAdminStore((s) => s.kycQueue)
  const dailyVolume = useAdminStore((s) => s.dailyVolume)
  const resolveTransaction = useAdminStore((s) => s.resolveTransaction)
  const approveKyc = useAdminStore((s) => s.approveKyc)
  const rejectKyc = useAdminStore((s) => s.rejectKyc)

  const activeUsers = users.filter((u) => u.status === 'active').length
  const suspectCount = transactions.filter((t) => t.status === 'Suspect').length
  const toReviewCount = transactions.filter((t) => t.status === 'Suspect' || t.status === 'En cours').length
  const monthlyVolume = useMemo(() => dailyVolume.reduce((sum, d) => sum + d.amount, 0), [dailyVolume])

  const stats = [
    { icon: Users, color: 'bg-indigo-100', textColor: 'text-indigo-700', label: 'Utilisateurs actifs', value: activeUsers.toLocaleString('fr-FR'), delta: '↗ +42 ce mois', deltaColor: 'text-emerald-600' },
    { icon: ArrowLeftRight, color: 'bg-emerald-100', textColor: 'text-emerald-700', label: 'Volume transactions (juin)', value: formatCompact(monthlyVolume), delta: '↗ +18% vs mai', deltaColor: 'text-emerald-600' },
    { icon: Clock, color: 'bg-amber-100', textColor: 'text-amber-700', label: 'KYC en attente', value: String(kycQueue.length), delta: 'À traiter', deltaColor: 'text-amber-600' },
    { icon: AlertTriangle, color: 'bg-rose-100', textColor: 'text-rose-700', label: 'Transactions suspectes', value: String(suspectCount), delta: 'À examiner', deltaColor: 'text-rose-600' },
  ]

  return (
    <>
      <AdminTopbar title="Vue d'ensemble" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          {stats.map((s) => (
            <Card key={s.label} className="p-5">
              <div className={`mb-4 flex h-11 w-11 items-center justify-center rounded-xl ${s.color} ${s.textColor}`}>
                <s.icon className="h-5 w-5" />
              </div>
              <p className="text-sm text-slate-500">{s.label}</p>
              <p className="mt-1 text-2xl font-bold text-slate-900">{s.value}</p>
              <p className={`mt-1 text-xs font-medium ${s.deltaColor}`}>{s.delta}</p>
            </Card>
          ))}
        </div>

        <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
          <Card className="p-5 sm:p-6">
            <div className="mb-2 flex items-center justify-between">
              <p className="text-base font-semibold text-slate-900">Transactions récentes</p>
              <span className="rounded-full bg-amber-50 px-3 py-1 text-xs font-semibold text-amber-700">
                {toReviewCount} à examiner
              </span>
            </div>
            <div className="divide-y divide-slate-100">
              {transactions.slice(0, 4).map((tx) => {
                const Icon = kindIcon[tx.kind]
                const isSuspect = tx.status === 'Suspect'
                return (
                  <div key={tx.id} className="flex items-center gap-3 py-3.5">
                    <div
                      className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-xl ${
                        isSuspect ? 'bg-rose-50 text-rose-600' : 'bg-slate-100 text-slate-500'
                      }`}
                    >
                      <Icon className="h-[18px] w-[18px]" />
                    </div>
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-sm font-medium text-slate-900">{tx.label}</p>
                      <p className="truncate text-xs text-slate-400">{tx.meta}</p>
                    </div>
                    <div className="flex shrink-0 flex-col items-end gap-1">
                      <span className={`text-sm font-semibold ${tx.amount >= 0 ? 'text-emerald-600' : 'text-slate-900'}`}>
                        {formatSigned(tx.amount)}
                      </span>
                      <StatusBadge status={tx.status} />
                    </div>
                    {(tx.status === 'Suspect' || tx.status === 'En cours') && (
                      <button
                        onClick={() => resolveTransaction(tx.id)}
                        className="ml-2 shrink-0 rounded-lg border border-slate-200 px-2.5 py-1 text-xs font-semibold text-slate-600 hover:bg-slate-50"
                      >
                        Résoudre
                      </button>
                    )}
                  </div>
                )
              })}
            </div>
          </Card>

          <Card className="p-5 sm:p-6">
            <div className="mb-2 flex items-center justify-between">
              <p className="text-base font-semibold text-slate-900">Validations KYC</p>
              <span className="rounded-full bg-brand-50 px-3 py-1 text-xs font-semibold text-brand-700">
                {kycQueue.length} en attente
              </span>
            </div>
            <div className="divide-y divide-slate-100">
              {kycQueue.length === 0 && <p className="py-8 text-center text-sm text-slate-400">Aucun dossier en attente.</p>}
              {kycQueue.slice(0, 4).map((k) => (
                <div key={k.id} className="flex items-center gap-3 py-3.5">
                  <Avatar initials={k.initials} tone="brand" size="sm" />
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-medium text-slate-900">{k.name}</p>
                    <p className="truncate text-xs text-slate-400">
                      {k.submittedDate} · {k.docType}
                    </p>
                  </div>
                  <div className="flex shrink-0 gap-2">
                    <Button className="!px-3 !py-1.5 text-xs" onClick={() => approveKyc(k.id)}>
                      ✓ Valider
                    </Button>
                    <Button variant="secondary" className="!px-2.5 !py-1.5 text-xs text-rose-600" onClick={() => rejectKyc(k.id)}>
                      ✕
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          </Card>
        </div>

        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <p className="text-base font-semibold text-slate-900">Volume journalier — juin 2026 (FCFA)</p>
            <span className="rounded-full bg-emerald-50 px-3 py-1 text-xs font-semibold text-emerald-700">Temps réel</span>
          </div>
          <VolumeChart data={dailyVolume} highlightDay={9} />
        </Card>
      </PageContainer>
    </>
  )
}
