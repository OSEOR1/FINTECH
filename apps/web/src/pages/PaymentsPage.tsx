import { useNavigate } from 'react-router-dom'
import { ChevronRight } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { formatCFA } from '../lib/format'

const groups = [
  {
    title: 'Mobile money',
    items: [
      { id: 'flooz', name: 'Flooz — Moov Togo', desc: 'Recharge & transfert', color: 'bg-amber-100', textColor: 'text-amber-700', code: 'FL', to: '/recharge' },
      { id: 'tmoney', name: 'T-Money — Togocel', desc: 'Recharge & transfert', color: 'bg-sky-100', textColor: 'text-sky-700', code: 'TM', to: '/recharge' },
      { id: 'wave', name: 'Wave', desc: 'Recharge & transfert', color: 'bg-emerald-100', textColor: 'text-emerald-700', code: 'WV', to: '/recharge' },
    ],
  },
  {
    title: 'Factures',
    items: [
      { id: 'ceet', name: 'CEET — Électricité', desc: 'Paiement facture', color: 'bg-rose-100', textColor: 'text-rose-700', code: 'CE', to: '/factures' },
      { id: 'yas', name: 'YAS — Eau', desc: 'Paiement facture', color: 'bg-cyan-100', textColor: 'text-cyan-700', code: 'YS', to: '/factures' },
    ],
  },
  {
    title: 'Crédit & data',
    items: [
      { id: 'togocel', name: 'Togocel — Crédit', desc: 'Crédit & forfait data', color: 'bg-indigo-100', textColor: 'text-indigo-700', code: 'TG', to: '/credit' },
      { id: 'moov', name: 'Moov — Crédit', desc: 'Crédit & forfait data', color: 'bg-amber-100', textColor: 'text-amber-700', code: 'MV', to: '/credit' },
    ],
  },
]

export default function PaymentsPage() {
  const navigate = useNavigate()
  const t = useT()
  const invoices = useAppStore((s) => s.invoices)
  const dueInvoices = invoices.filter((i) => i.status === 'due')

  return (
    <>
      <Topbar title="Paiements" subtitle="Mobile money, factures et crédit en un seul endroit" />
      <PageContainer>
        {dueInvoices.length > 0 && (
          <Card className="p-5 sm:p-6">
            <div className="mb-3 flex items-center justify-between">
              <p className="text-base font-semibold text-slate-900">{t('Factures à régler')}</p>
              <button onClick={() => navigate('/factures')} className="text-sm font-medium text-brand-600 hover:text-brand-700">
                {t('Voir tout')}
              </button>
            </div>
            <div className="space-y-2">
              {dueInvoices.map((inv) => (
                <button
                  key={inv.id}
                  onClick={() => navigate('/factures')}
                  className="flex w-full items-center justify-between rounded-xl border border-slate-100 p-3.5 text-left hover:bg-slate-50"
                >
                  <div className="flex items-center gap-3">
                    <div className={`flex h-10 w-10 items-center justify-center rounded-xl text-xs font-bold ${inv.color}`}>
                      {inv.provider.slice(0, 2).toUpperCase()}
                    </div>
                    <div>
                      <p className="text-sm font-medium text-slate-800">{inv.label}</p>
                      <p className="text-xs text-slate-400">{t('Échéance')} {inv.dueDate}</p>
                    </div>
                  </div>
                  <span className="text-sm font-semibold text-slate-900">{formatCFA(inv.amount)}</span>
                </button>
              ))}
            </div>
          </Card>
        )}

        {groups.map((group) => (
          <Card key={group.title} className="p-5 sm:p-6">
            <p className="mb-3 text-xs font-semibold uppercase tracking-wide text-slate-400">{t(group.title)}</p>
            <div className="divide-y divide-slate-100">
              {group.items.map((item) => (
                <button
                  key={item.id}
                  onClick={() => navigate(item.to, { state: { service: item.name } })}
                  className="flex w-full items-center gap-3 py-3.5 text-left hover:bg-slate-50"
                >
                  <div className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl text-xs font-bold ${item.color} ${item.textColor}`}>
                    {item.code}
                  </div>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-medium text-slate-800">{item.name}</p>
                    <p className="text-xs text-slate-400">{t(item.desc)}</p>
                  </div>
                  <ChevronRight className="h-4 w-4 shrink-0 text-slate-300" />
                </button>
              ))}
            </div>
          </Card>
        ))}
      </PageContainer>
    </>
  )
}
