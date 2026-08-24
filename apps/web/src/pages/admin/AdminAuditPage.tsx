import { ScrollText } from 'lucide-react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import { useAdminStore } from '../../store/useAdminStore'

export default function AdminAuditPage() {
  const { openMobileNav } = useAdminUi()
  const auditLog = useAdminStore((s) => s.auditLog)

  return (
    <>
      <AdminTopbar title="Audit trail" subtitle="Historique des actions effectuées sur le back-office" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="divide-y divide-slate-100">
            {auditLog.map((entry) => (
              <div key={entry.id} className="flex items-start gap-3 py-3.5">
                <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-slate-100 text-slate-500">
                  <ScrollText className="h-4 w-4" />
                </div>
                <div className="min-w-0 flex-1">
                  <p className="text-sm font-medium text-slate-900">{entry.action}</p>
                  <p className="text-xs text-slate-500">{entry.detail}</p>
                </div>
                <div className="shrink-0 text-right">
                  <p className="text-xs font-medium text-slate-500">{entry.actor}</p>
                  <p className="text-xs text-slate-400">{new Date(entry.timestamp).toLocaleString('fr-FR')}</p>
                </div>
              </div>
            ))}
          </div>
        </Card>
      </PageContainer>
    </>
  )
}
