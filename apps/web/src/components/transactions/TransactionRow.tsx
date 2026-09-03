import type { Transaction } from '../../types'
import { formatSigned } from '../../lib/format'
import { useT } from '../../i18n/I18nContext'
import TransactionIcon from './TransactionIcon'

export default function TransactionRow({ tx }: { tx: Transaction }) {
  const t = useT()
  return (
    <div className="flex items-center gap-3 py-3.5">
      <TransactionIcon kind={tx.kind} />
      <div className="min-w-0 flex-1">
        <p className="truncate text-sm font-medium text-slate-900">{tx.label}</p>
        <p className="text-xs text-slate-400">{t(tx.meta)}</p>
      </div>
      <span className={`shrink-0 text-sm font-semibold ${tx.amount >= 0 ? 'text-emerald-600' : 'text-slate-900'}`}>
        {formatSigned(tx.amount)}
      </span>
    </div>
  )
}
