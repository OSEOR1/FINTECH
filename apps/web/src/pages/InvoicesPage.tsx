import { useState } from 'react'
import { Zap, Plus } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Modal from '../components/ui/Modal'
import InvoicePaymentModal from '../components/ui/InvoicePaymentModal'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import { formatCFA, formatDateShort } from '../lib/format'
import type { Invoice } from '../types'

const CATEGORY_SUGGESTIONS = ['Électricité', 'Eau', 'Internet', 'Téléphone', 'Loyer', 'Autre']

function todayIso(): string {
  return new Date().toISOString().slice(0, 10)
}

export default function InvoicesPage() {
  const t = useT()
  const invoices = useAppStore((s) => s.invoices)
  const addInvoice = useAppStore((s) => s.addInvoice)
  const [selected, setSelected] = useState<Invoice | null>(null)

  const [addOpen, setAddOpen] = useState(false)
  const [provider, setProvider] = useState('')
  const [category, setCategory] = useState('')
  const [amount, setAmount] = useState('')
  const [dueDate, setDueDate] = useState(todayIso())
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  const due = invoices.filter((i) => i.status === 'due')
  const paid = invoices.filter((i) => i.status === 'paid')
  const amountNum = Number(amount.replace(/\D/g, '')) || 0

  function resetForm() {
    setProvider('')
    setCategory('')
    setAmount('')
    setDueDate(todayIso())
    setError('')
  }

  async function handleAdd(e: React.FormEvent) {
    e.preventDefault()
    if (!provider.trim() || !category.trim()) {
      setError('Renseignez le fournisseur et la catégorie.')
      return
    }
    if (!amountNum) {
      setError('Entrez un montant valide.')
      return
    }
    setError('')
    setSubmitting(true)
    try {
      await addInvoice({
        provider: provider.trim(),
        category: category.trim(),
        amount: amountNum,
        dueDate: formatDateShort(new Date(dueDate)),
      })
      setAddOpen(false)
      resetForm()
    } catch {
      setError("Impossible d'ajouter la facture. Réessayez.")
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <>
      <Topbar title="Factures" subtitle="Suivez et réglez vos factures récurrentes" />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <Zap className="h-5 w-5 text-amber-500" />
              <p className="text-base font-semibold text-slate-900">{t('Factures à régler')} ({due.length})</p>
            </div>
            <Button onClick={() => setAddOpen(true)} className="!px-3.5 !py-2 text-xs" icon={<Plus className="h-4 w-4" />}>
              {t('Ajouter une facture')}
            </Button>
          </div>
          {due.length === 0 ? (
            <p className="py-6 text-center text-sm text-slate-400">
              {t('Aucune facture en attente. Reçu une facture ailleurs ? Ajoutez-la pour la régler ici.')}
            </p>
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
                        {t('Échéance')} {inv.dueDate} · {t('Réf.')} {inv.ref}
                      </p>
                    </div>
                  </div>
                  <div className="flex items-center gap-3 sm:flex-col sm:items-end sm:gap-1">
                    <span className="text-sm font-semibold text-slate-900">{formatCFA(inv.amount)}</span>
                    <Button variant="secondary" className="!px-3 !py-1.5 text-xs" onClick={() => setSelected(inv)}>
                      {t('Payer')}
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">{t('Historique des factures payées')}</p>
          {paid.length === 0 ? (
            <p className="py-4 text-center text-sm text-slate-400">{t('Aucune facture payée pour le moment.')}</p>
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
                      <p className="text-xs text-slate-400">{t('Réf.')} {inv.ref}</p>
                    </div>
                  </div>
                  <span className="text-sm font-semibold text-emerald-600">{formatCFA(inv.amount)}</span>
                </div>
              ))}
            </div>
          )}
        </Card>
      </PageContainer>

      <InvoicePaymentModal open={!!selected} onClose={() => setSelected(null)} invoice={selected} />

      <Modal
        open={addOpen}
        onClose={() => {
          setAddOpen(false)
          resetForm()
        }}
        title="Ajouter une facture"
      >
        <form onSubmit={handleAdd} className="space-y-4">
          <p className="text-xs text-slate-400">
            {t('Notez ici une facture que vous avez reçue (papier, SMS, email...) pour la régler depuis easyExchange.')}
          </p>
          {error && <div className="rounded-xl bg-rose-50 px-3.5 py-2.5 text-sm font-medium text-rose-600">{t(error)}</div>}

          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Fournisseur')}</label>
            <input
              value={provider}
              onChange={(e) => {
                setProvider(e.target.value)
                setError('')
              }}
              placeholder="ex. CEET, Togo des Eaux, Canal+..."
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
          </div>

          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Catégorie')}</label>
            <input
              value={category}
              onChange={(e) => {
                setCategory(e.target.value)
                setError('')
              }}
              placeholder="ex. Électricité"
              className="mb-2 w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
            <div className="flex flex-wrap gap-1.5">
              {CATEGORY_SUGGESTIONS.map((c) => (
                <button
                  type="button"
                  key={c}
                  onClick={() => setCategory(c)}
                  className="rounded-full bg-slate-100 px-3 py-1 text-xs font-medium text-slate-600 hover:bg-slate-200"
                >
                  {t(c)}
                </button>
              ))}
            </div>
          </div>

          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Montant (FCFA)')}</label>
            <input
              value={amount}
              onChange={(e) => {
                setAmount(e.target.value.replace(/\D/g, ''))
                setError('')
              }}
              inputMode="numeric"
              placeholder="12 500"
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
          </div>

          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Échéance')}</label>
            <input
              type="date"
              value={dueDate}
              min={todayIso()}
              onChange={(e) => setDueDate(e.target.value)}
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
          </div>

          <Button type="submit" fullWidth disabled={submitting}>
            {submitting ? t('Ajout...') : t('Ajouter la facture')}
          </Button>
        </form>
      </Modal>
    </>
  )
}
