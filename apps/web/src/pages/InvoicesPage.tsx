import { useState } from 'react'
import { Zap } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import ConfirmPinModal from '../components/ui/ConfirmPinModal'
import { useAppStore } from '../store/useAppStore'
import { formatCFA } from '../lib/format'
import type { Invoice } from '../types'

export default function InvoicesPage() {
  const invoices = useAppStore((s) => s.invoices)
  const payInvoice = useAppStore((s) => s.payInvoice)
  const [selected, setSelected] = useState<Invoice | null>(null)

  const due = invoices.filter((i) => i.status === 'due')
  const paid = invoices.filter((i) => i.status === 'paid')

  return (
    <>
      <Topbar title="Factures" subtitle="Suivez et réglez vos factures récurrentes" />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center gap-2">
            <Zap className="h-5 w-5 text-amber-500" />
            <p className="text-base font-semibold text-slate-900">Factures à régler ({due.length})</p>
          </div>
          {due.length === 0 ? (
            <p className="py-6 text-center text-sm text-slate-400">Aucune facture en attente. Vous êtes à jour !</p>
          ) : (
            <div className="space-y-3">
              {due.map((inv) => (
                <div key={inv.id} className="flex flex-col gap-3 rounded-xl border border-slate-100 p-4 sm:flex-row sm:items-center sm:justify-between">
                  <div className="flex items-center gap-3">
                    <div className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl text-xs font-bold ${inv.color}`}>
                      {inv.provider.slice(0, 2).toUpperCase()}
                    </div>
                    <div>
                      <p className="text-sm font-medium text-slate-800">{inv.label}</p>
                      <p className="text-xs text-slate-400">
                        Échéance {inv.dueDate} · Réf. {inv.ref}
                      </p>
                    </div>
                  </div>
                  <div className="flex items-center gap-3 sm:flex-col sm:items-end sm:gap-1">
                    <span className="text-sm font-semibold text-slate-900">{formatCFA(inv.amount)}</span>
                    <Button variant="secondary" className="!px-3 !py-1.5 text-xs" onClick={() => setSelected(inv)}>
                      Payer
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">Historique des factures payées</p>
          {paid.length === 0 ? (
            <p className="py-4 text-center text-sm text-slate-400">Aucune facture payée pour le moment.</p>
          ) : (
            <div className="divide-y divide-slate-100">
              {paid.map((inv) => (
                <div key={inv.id} className="flex items-center justify-between py-3.5">
                  <div className="flex items-center gap-3">
                    <div className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl text-[10px] font-bold ${inv.color}`}>
                      {inv.provider.slice(0, 2).toUpperCase()}
                    </div>
                    <div>
                      <p className="text-sm font-medium text-slate-800">{inv.label}</p>
                      <p className="text-xs text-slate-400">Réf. {inv.ref}</p>
                    </div>
                  </div>
                  <span className="text-sm font-semibold text-emerald-600">{formatCFA(inv.amount)}</span>
                </div>
              ))}
            </div>
          )}
        </Card>
      </PageContainer>

      <ConfirmPinModal
        open={!!selected}
        onClose={() => setSelected(null)}
        title={selected?.label ?? ''}
        summaryLabel="Montant de la facture"
        amount={selected?.amount ?? 0}
        confirmLabel="Payer la facture"
        onConfirm={() => (selected ? payInvoice(selected.id) : Promise.resolve(undefined))}
      />
    </>
  )
}
