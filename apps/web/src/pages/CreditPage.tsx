import { useState } from 'react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import ConfirmPinModal from '../components/ui/ConfirmPinModal'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { formatCFA } from '../lib/format'
import type { CreditPlan, Operator } from '../types'

export default function CreditPage() {
  const t = useT()
  const operators = useAppStore((s) => s.operators)
  const buyPlan = useAppStore((s) => s.buyPlan)
  const [selection, setSelection] = useState<{ operator: Operator; plan: CreditPlan } | null>(null)

  return (
    <>
      <Topbar title="Crédit & forfaits" subtitle="Achetez du crédit ou un forfait internet en un clic" />
      <PageContainer>
        {operators.map((op) => (
          <Card key={op.id} className="p-5 sm:p-6">
            <div className="mb-4 flex items-center gap-3">
              <div className={`flex h-11 w-11 items-center justify-center rounded-xl text-xs font-bold ${op.color} ${op.textColor}`}>
                {op.id.slice(0, 2).toUpperCase()}
              </div>
              <p className="text-base font-semibold text-slate-900">{op.name}</p>
            </div>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              {op.plans.map((plan) => (
                <button
                  key={plan.id}
                  onClick={() => setSelection({ operator: op, plan })}
                  className="flex items-center justify-between rounded-xl border border-slate-100 p-4 text-left transition-colors hover:border-brand-300 hover:bg-brand-50/40"
                >
                  <div>
                    <p className="text-sm font-medium text-slate-800">{plan.label}</p>
                    <p className="text-xs text-slate-400">{plan.detail}</p>
                  </div>
                  <span className="text-sm font-bold text-brand-700">{formatCFA(plan.price)}</span>
                </button>
              ))}
            </div>
          </Card>
        ))}
        {operators.length === 0 && (
          <Card className="p-8 text-center text-sm text-slate-400">{t('Aucun opérateur disponible pour le moment.')}</Card>
        )}
      </PageContainer>

      <ConfirmPinModal
        open={!!selection}
        onClose={() => setSelection(null)}
        title={selection?.plan.label ?? ''}
        summaryLabel={selection?.operator.name ?? ''}
        amount={selection?.plan.price ?? 0}
        confirmLabel={t("Confirmer l'achat")}
        onConfirm={(pin) => (selection ? buyPlan(selection.plan.id, pin) : Promise.resolve(undefined))}
      />
    </>
  )
}
