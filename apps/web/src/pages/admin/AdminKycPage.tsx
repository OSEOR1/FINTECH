import { FileText } from 'lucide-react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import Button from '../../components/ui/Button'
import Avatar from '../../components/ui/Avatar'
import { useAdminStore } from '../../store/useAdminStore'

export default function AdminKycPage() {
  const { openMobileNav } = useAdminUi()
  const kycQueue = useAdminStore((s) => s.kycQueue)
  const approveKyc = useAdminStore((s) => s.approveKyc)
  const rejectKyc = useAdminStore((s) => s.rejectKyc)

  return (
    <>
      <AdminTopbar title="KYC en attente" subtitle="Validez les dossiers d'identité soumis par les utilisateurs" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <p className="text-base font-semibold text-slate-900">Dossiers à traiter ({kycQueue.length})</p>
          </div>
          {kycQueue.length === 0 ? (
            <p className="py-10 text-center text-sm text-slate-400">Aucun dossier en attente. Tout est à jour !</p>
          ) : (
            <div className="space-y-3">
              {kycQueue.map((k) => (
                <div key={k.id} className="flex flex-col gap-3 rounded-xl border border-slate-100 p-4 sm:flex-row sm:items-center sm:justify-between">
                  <div className="flex items-center gap-3">
                    <Avatar initials={k.initials} tone="brand" />
                    <div>
                      <p className="text-sm font-semibold text-slate-900">{k.name}</p>
                      <p className="text-xs text-slate-400">{k.submittedDate}</p>
                      <span className="mt-1 inline-flex items-center gap-1 rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-medium text-slate-600">
                        <FileText className="h-3 w-3" />
                        {k.docType}
                      </span>
                    </div>
                  </div>
                  <div className="flex shrink-0 gap-2">
                    <Button onClick={() => approveKyc(k.id)}>✓ Valider le dossier</Button>
                    <Button variant="secondary" className="text-rose-600" onClick={() => rejectKyc(k.id)}>
                      ✕ Rejeter
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>
      </PageContainer>
    </>
  )
}
