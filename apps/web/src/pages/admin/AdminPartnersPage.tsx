import { RefreshCw, Plug } from 'lucide-react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import { Pill } from '../../components/ui/Badge'
import { useAdminStore } from '../../store/useAdminStore'

export default function AdminPartnersPage() {
  const { openMobileNav } = useAdminUi()
  const apiPartners = useAdminStore((s) => s.apiPartners)
  const toggleApiPartner = useAdminStore((s) => s.toggleApiPartner)
  const regenerateApiKey = useAdminStore((s) => s.regenerateApiKey)

  return (
    <>
      <AdminTopbar title="Partenaires API" subtitle="Gérez les accès et clés API des intégrations tierces" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <div className="space-y-3">
          {apiPartners.map((p) => (
            <Card key={p.id} className="flex flex-col gap-4 p-5 sm:flex-row sm:items-center sm:justify-between">
              <div className="flex items-start gap-3">
                <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-indigo-100 text-indigo-700">
                  <Plug className="h-5 w-5" />
                </div>
                <div className="min-w-0">
                  <div className="flex items-center gap-2">
                    <p className="text-sm font-semibold text-slate-900">{p.name}</p>
                    <Pill tone={p.status === 'active' ? 'emerald' : 'slate'}>{p.status === 'active' ? 'Actif' : 'Révoqué'}</Pill>
                  </div>
                  <p className="mt-0.5 font-mono text-xs text-slate-500">{p.keyMasked}</p>
                  <p className="mt-0.5 truncate text-xs text-slate-400">{p.webhookUrl}</p>
                  <p className="mt-0.5 text-xs text-slate-400">Créé le {p.createdAt}</p>
                </div>
              </div>
              <div className="flex shrink-0 gap-2">
                <button
                  onClick={() => regenerateApiKey(p.id)}
                  className="flex items-center gap-1.5 rounded-lg border border-slate-200 px-3 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-50"
                >
                  <RefreshCw className="h-3.5 w-3.5" />
                  Régénérer
                </button>
                <button
                  onClick={() => toggleApiPartner(p.id)}
                  className={`rounded-lg border px-3 py-1.5 text-xs font-semibold transition-colors ${
                    p.status === 'active'
                      ? 'border-rose-200 text-rose-600 hover:bg-rose-50'
                      : 'border-emerald-200 text-emerald-600 hover:bg-emerald-50'
                  }`}
                >
                  {p.status === 'active' ? 'Révoquer' : 'Réactiver'}
                </button>
              </div>
            </Card>
          ))}
        </div>
      </PageContainer>
    </>
  )
}
