import { useNavigate } from 'react-router-dom'
import { Plus, Send, Download, FileText } from 'lucide-react'
import Card from '../ui/Card'
import IconTile from '../ui/IconTile'
import { useT } from '../../i18n/I18nContext'

const actions = [
  { key: 'recharge', label: 'Recharger', icon: Plus, color: 'bg-brand-50', textColor: 'text-brand-600', to: '/recharge' },
  { key: 'send', label: 'Envoyer', icon: Send, color: 'bg-emerald-50', textColor: 'text-emerald-600', to: '/transferts/envoyer' },
  { key: 'withdraw', label: 'Retirer', icon: Download, color: 'bg-amber-50', textColor: 'text-amber-600', to: '/retrait' },
  { key: 'pay', label: 'Payer', icon: FileText, color: 'bg-rose-50', textColor: 'text-rose-600', to: '/paiements' },
]

export default function QuickActions() {
  const navigate = useNavigate()
  const t = useT()
  return (
    <div className="grid grid-cols-2 gap-3 sm:gap-4 md:grid-cols-4">
      {actions.map((action) => (
        <Card
          key={action.key}
          onClick={() => navigate(action.to)}
          className="flex cursor-pointer flex-col items-center gap-3 py-6 transition-transform hover:-translate-y-0.5 hover:shadow-md"
        >
          <IconTile color={action.color} textColor={action.textColor} size="lg">
            <action.icon className="h-6 w-6" />
          </IconTile>
          <span className="text-sm font-semibold text-slate-800">{t(action.label)}</span>
        </Card>
      ))}
    </div>
  )
}
