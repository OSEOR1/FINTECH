import { useState } from 'react'
import { Activity, AlertTriangle, Bell, Menu } from 'lucide-react'
import { useAdminStore } from '../../store/useAdminStore'

interface AdminTopbarProps {
  title: string
  subtitle?: string
  onOpenMobileNav: () => void
}

export default function AdminTopbar({ title, subtitle, onOpenMobileNav }: AdminTopbarProps) {
  const maintenanceMode = useAdminStore((s) => s.settings.maintenanceMode)
  const kycPending = useAdminStore((s) => s.kycQueue.length)
  const suspectCount = useAdminStore((s) => s.transactions).filter((t) => t.status === 'Suspect').length
  const [notifOpen, setNotifOpen] = useState(false)

  const alertCount = kycPending + suspectCount

  return (
    <header className="flex items-center justify-between gap-4 px-4 py-6 sm:px-6 md:px-8">
      <div className="flex items-center gap-3">
        <button
          onClick={onOpenMobileNav}
          className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-white text-slate-500 shadow-card md:hidden"
        >
          <Menu className="h-[18px] w-[18px]" />
        </button>
        <div>
          <h1 className="text-xl font-bold text-slate-900 sm:text-2xl">{title}</h1>
          {subtitle && <p className="mt-0.5 text-sm text-slate-500">{subtitle}</p>}
        </div>
      </div>

      <div className="flex items-center gap-2 sm:gap-3">
        {maintenanceMode ? (
          <span className="hidden items-center gap-1.5 rounded-full bg-amber-50 px-3.5 py-1.5 text-xs font-semibold text-amber-700 sm:flex">
            <AlertTriangle className="h-3.5 w-3.5" />
            Maintenance en cours
          </span>
        ) : (
          <span className="hidden items-center gap-1.5 rounded-full bg-emerald-50 px-3.5 py-1.5 text-xs font-semibold text-emerald-700 sm:flex">
            <Activity className="h-3.5 w-3.5" />
            Système opérationnel
          </span>
        )}

        <div className="relative">
          <button
            onClick={() => setNotifOpen((v) => !v)}
            className="relative flex h-10 w-10 items-center justify-center rounded-full bg-white text-slate-500 shadow-card hover:text-slate-700"
          >
            <Bell className="h-[18px] w-[18px]" />
            {alertCount > 0 && <span className="absolute right-2.5 top-2.5 h-2 w-2 rounded-full bg-rose-500" />}
          </button>
          {notifOpen && (
            <div className="animate-pop-in absolute right-0 z-50 mt-2 w-72 rounded-xl border border-slate-100 bg-white p-2 shadow-xl">
              <p className="px-3 py-2 text-xs font-semibold uppercase tracking-wide text-slate-400">À traiter</p>
              <div className="rounded-lg px-3 py-2.5 text-sm text-slate-600 hover:bg-slate-50">
                {kycPending} dossier{kycPending > 1 ? 's' : ''} KYC en attente
              </div>
              <div className="rounded-lg px-3 py-2.5 text-sm text-slate-600 hover:bg-slate-50">
                {suspectCount} transaction{suspectCount > 1 ? 's' : ''} suspecte{suspectCount > 1 ? 's' : ''}
              </div>
              {alertCount === 0 && <p className="px-3 py-4 text-center text-sm text-slate-400">Rien à signaler</p>}
            </div>
          )}
        </div>
      </div>
    </header>
  )
}
