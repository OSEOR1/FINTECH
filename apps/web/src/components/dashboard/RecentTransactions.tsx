import { useNavigate } from 'react-router-dom'
import { useAppStore } from '../../store/useAppStore'
import Card from '../ui/Card'
import TransactionRow from '../transactions/TransactionRow'

export default function RecentTransactions() {
  const navigate = useNavigate()
  const transactions = useAppStore((s) => s.transactions)

  return (
    <Card className="p-5 sm:p-6">
      <div className="mb-1 flex items-center justify-between">
        <p className="text-base font-semibold text-slate-900">Dernières transactions</p>
        <button onClick={() => navigate('/portefeuille')} className="text-sm font-medium text-brand-600 hover:text-brand-700">
          Voir tout
        </button>
      </div>
      <div className="divide-y divide-slate-100">
        {transactions.slice(0, 4).map((tx) => (
          <TransactionRow key={tx.id} tx={tx} />
        ))}
      </div>
    </Card>
  )
}
