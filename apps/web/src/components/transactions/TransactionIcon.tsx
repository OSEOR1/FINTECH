import { ArrowDownLeft, ArrowUpRight, ArrowLeftRight, Zap, Smartphone } from 'lucide-react'
import type { TransactionKind } from '../../types'
import IconTile from '../ui/IconTile'

const config: Record<TransactionKind, { icon: typeof ArrowDownLeft; color: string; textColor: string }> = {
  recharge: { icon: ArrowDownLeft, color: 'bg-emerald-50', textColor: 'text-emerald-600' },
  transfer_in: { icon: ArrowDownLeft, color: 'bg-emerald-50', textColor: 'text-emerald-600' },
  transfer_out: { icon: ArrowUpRight, color: 'bg-rose-50', textColor: 'text-rose-600' },
  withdrawal: { icon: ArrowUpRight, color: 'bg-rose-50', textColor: 'text-rose-600' },
  bill: { icon: Zap, color: 'bg-amber-50', textColor: 'text-amber-600' },
  credit: { icon: Smartphone, color: 'bg-indigo-50', textColor: 'text-indigo-600' },
  // Internal moves between the user's own pockets — the backend hides these
  // from history by default, so this is only a fallback if one ever shows.
  move: { icon: ArrowLeftRight, color: 'bg-slate-100', textColor: 'text-slate-600' },
}

export default function TransactionIcon({ kind }: { kind: TransactionKind }) {
  const { icon: Icon, color, textColor } = config[kind]
  return (
    <IconTile color={color} textColor={textColor} size="sm">
      <Icon className="h-4 w-4" />
    </IconTile>
  )
}
