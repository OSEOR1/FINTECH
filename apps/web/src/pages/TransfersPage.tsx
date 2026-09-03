import { useNavigate } from 'react-router-dom'
import { Send, Plus } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Avatar from '../components/ui/Avatar'
import TransactionRow from '../components/transactions/TransactionRow'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'

export default function TransfersPage() {
  const navigate = useNavigate()
  const t = useT()
  const contacts = useAppStore((s) => s.contacts)
  const transactions = useAppStore((s) => s.transactions)
  const transferHistory = transactions.filter((t) => t.kind === 'transfer_out' || t.kind === 'transfer_in')

  return (
    <>
      <Topbar title="Transferts" subtitle="Envoyez de l'argent instantanément à vos proches" />
      <PageContainer>
        <Card className="flex flex-col items-start justify-between gap-4 p-6 sm:flex-row sm:items-center">
          <div>
            <p className="text-base font-semibold text-slate-900">{t("Envoyer de l'argent")}</p>
            <p className="mt-1 text-sm text-slate-500">{t('Transfert instantané, frais fixes de 250 FCFA')}</p>
          </div>
          <Button icon={<Send className="h-4 w-4" />} onClick={() => navigate('/transferts/envoyer')}>
            {t('Nouveau transfert')}
          </Button>
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">{t('Contacts fréquents')}</p>
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
            {contacts.map((c) => (
              <button
                key={c.id}
                onClick={() => navigate('/transferts/envoyer', { state: { contactId: c.id } })}
                className="flex flex-col items-center gap-2 rounded-xl border border-slate-100 p-4 text-center transition-colors hover:border-brand-200 hover:bg-brand-50/40"
              >
                <Avatar initials={c.initials} tone="brand" />
                <span className="truncate text-xs font-medium text-slate-700">{c.name}</span>
              </button>
            ))}
            <button
              onClick={() => navigate('/transferts/envoyer')}
              className="flex flex-col items-center justify-center gap-2 rounded-xl border border-dashed border-slate-200 p-4 text-center text-slate-400 transition-colors hover:border-brand-300 hover:text-brand-600"
            >
              <div className="flex h-11 w-11 items-center justify-center rounded-full bg-slate-50">
                <Plus className="h-5 w-5" />
              </div>
              <span className="text-xs font-medium">{t('Nouveau')}</span>
            </button>
          </div>
        </Card>

        <Card className="p-5 sm:p-6">
          <p className="mb-2 text-base font-semibold text-slate-900">{t('Historique des transferts')}</p>
          <div className="divide-y divide-slate-100">
            {transferHistory.length === 0 && (
              <p className="py-8 text-center text-sm text-slate-400">{t('Aucun transfert pour le moment.')}</p>
            )}
            {transferHistory.map((tx) => (
              <TransactionRow key={tx.id} tx={tx} />
            ))}
          </div>
        </Card>
      </PageContainer>
    </>
  )
}
