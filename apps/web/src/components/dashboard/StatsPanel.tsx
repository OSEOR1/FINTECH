import { useMemo } from 'react'
import { ArrowUpRight, ArrowDownRight } from 'lucide-react'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'
import { formatAmount } from '../../lib/format'
import Card from '../ui/Card'

export default function StatsPanel() {
  const t = useT()
  const transactions = useAppStore((s) => s.transactions)

  const stats = useMemo(() => {
    const totalReceived = transactions
      .filter((t) => t.kind === 'recharge' || t.kind === 'transfer_in')
      .reduce((sum, t) => sum + t.amount, 0)
    const totalSent = transactions
      .filter((t) => t.kind === 'transfer_out' || t.kind === 'withdrawal')
      .reduce((sum, t) => sum + Math.abs(t.amount), 0)
    const billsPaid = transactions.filter((t) => t.kind === 'bill').length
    const p2p = transactions.filter((t) => t.kind === 'transfer_out' || t.kind === 'transfer_in').length
    return { totalReceived, totalSent, billsPaid, p2p }
  }, [transactions])

  return (
    <Card className="p-5 sm:p-6">
      <p className="mb-4 text-base font-semibold text-slate-900">{t('Statistiques du mois')}</p>
      <div className="grid grid-cols-2 gap-3">
        <div className="rounded-xl bg-slate-50 p-4">
          <p className="text-xs text-slate-500">{t('Total reçu')}</p>
          <p className="mt-1 text-xl font-bold text-slate-900">{formatAmount(stats.totalReceived)}</p>
          <span className="mt-1 inline-flex items-center gap-0.5 text-xs font-medium text-emerald-600">
            <ArrowUpRight className="h-3 w-3" /> +12%
          </span>
        </div>
        <div className="rounded-xl bg-slate-50 p-4">
          <p className="text-xs text-slate-500">{t('Total envoyé')}</p>
          <p className="mt-1 text-xl font-bold text-slate-900">{formatAmount(stats.totalSent)}</p>
          <span className="mt-1 inline-flex items-center gap-0.5 text-xs font-medium text-rose-500">
            <ArrowDownRight className="h-3 w-3" /> +5%
          </span>
        </div>
        <div className="rounded-xl bg-slate-50 p-4">
          <p className="text-xs text-slate-500">{t('Factures payées')}</p>
          <p className="mt-1 text-xl font-bold text-slate-900">{stats.billsPaid}</p>
          <p className="mt-1 text-xs text-slate-400">{t('ce mois')}</p>
        </div>
        <div className="rounded-xl bg-slate-50 p-4">
          <p className="text-xs text-slate-500">{t('Transferts P2P')}</p>
          <p className="mt-1 text-xl font-bold text-slate-900">{stats.p2p}</p>
          <p className="mt-1 text-xs text-slate-400">{t('ce mois')}</p>
        </div>
      </div>
    </Card>
  )
}
