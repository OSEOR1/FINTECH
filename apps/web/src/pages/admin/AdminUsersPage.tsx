import { useMemo, useState } from 'react'
import { Search } from 'lucide-react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import Avatar from '../../components/ui/Avatar'
import { Pill } from '../../components/ui/Badge'
import { useAdminStore } from '../../store/useAdminStore'
import { formatCFA } from '../../lib/format'

export default function AdminUsersPage() {
  const { openMobileNav } = useAdminUi()
  const users = useAdminStore((s) => s.users)
  const toggleUserStatus = useAdminStore((s) => s.toggleUserStatus)

  const [query, setQuery] = useState('')
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'suspended'>('all')

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase()
    return users.filter((u) => {
      const matchesQuery = !q || u.name.toLowerCase().includes(q) || u.phone.includes(q) || u.email.toLowerCase().includes(q)
      const matchesStatus = statusFilter === 'all' || u.status === statusFilter
      return matchesQuery && matchesStatus
    })
  }, [users, query, statusFilter])

  return (
    <>
      <AdminTopbar title="Utilisateurs" subtitle={`${users.length} comptes enregistrés`} onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
            <div className="flex items-center gap-2 rounded-xl border border-slate-200 px-3 py-2">
              <Search className="h-4 w-4 text-slate-400" />
              <input
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder="Rechercher un utilisateur..."
                className="w-full text-sm outline-none placeholder:text-slate-400 sm:w-72"
              />
            </div>
            <div className="flex gap-2">
              {(['all', 'active', 'suspended'] as const).map((s) => (
                <button
                  key={s}
                  onClick={() => setStatusFilter(s)}
                  className={`rounded-full px-3.5 py-1.5 text-xs font-semibold transition-colors ${
                    statusFilter === s ? 'bg-brand-600 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                  }`}
                >
                  {s === 'all' ? 'Tous' : s === 'active' ? 'Actifs' : 'Suspendus'}
                </button>
              ))}
            </div>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full min-w-[720px] text-left text-sm">
              <thead>
                <tr className="border-b border-slate-100 text-xs uppercase tracking-wide text-slate-400">
                  <th className="pb-3 font-semibold">Utilisateur</th>
                  <th className="pb-3 font-semibold">Contact</th>
                  <th className="pb-3 font-semibold">Inscription</th>
                  <th className="pb-3 font-semibold">KYC</th>
                  <th className="pb-3 font-semibold">Solde</th>
                  <th className="pb-3 font-semibold">Statut</th>
                  <th className="pb-3 font-semibold text-right">Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filtered.map((u) => (
                  <tr key={u.id}>
                    <td className="py-3.5">
                      <div className="flex items-center gap-3">
                        <Avatar initials={u.initials} tone="brand" size="sm" />
                        <span className="font-medium text-slate-900">{u.name}</span>
                      </div>
                    </td>
                    <td className="py-3.5 text-slate-500">
                      <p>{u.phone}</p>
                      <p className="text-xs text-slate-400">{u.email}</p>
                    </td>
                    <td className="py-3.5 text-slate-500">{u.joinDate}</td>
                    <td className="py-3.5">
                      <Pill tone="brand">Niveau {u.kycLevel}</Pill>
                    </td>
                    <td className="py-3.5 font-medium text-slate-900">{formatCFA(u.balance)}</td>
                    <td className="py-3.5">
                      <Pill tone={u.status === 'active' ? 'emerald' : 'slate'}>
                        {u.status === 'active' ? 'Actif' : 'Suspendu'}
                      </Pill>
                    </td>
                    <td className="py-3.5 text-right">
                      <button
                        onClick={() => toggleUserStatus(u.id)}
                        className={`rounded-lg border px-3 py-1.5 text-xs font-semibold transition-colors ${
                          u.status === 'active'
                            ? 'border-rose-200 text-rose-600 hover:bg-rose-50'
                            : 'border-emerald-200 text-emerald-600 hover:bg-emerald-50'
                        }`}
                      >
                        {u.status === 'active' ? 'Suspendre' : 'Réactiver'}
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            {filtered.length === 0 && <p className="py-10 text-center text-sm text-slate-400">Aucun utilisateur trouvé.</p>}
          </div>
        </Card>
      </PageContainer>
    </>
  )
}
