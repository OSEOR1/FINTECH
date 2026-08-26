import { NavLink } from 'react-router-dom'
import { ArrowLeft, X } from 'lucide-react'
import { adminNavSections } from '../../config/adminNav'
import { useAdminStore } from '../../store/useAdminStore'
import { adminProfile } from '../../data/adminMockData'
import { CountBadge } from '../ui/Badge'

interface AdminSidebarProps {
  mobileOpen?: boolean
  onCloseMobile?: () => void
}

export default function AdminSidebar({ mobileOpen = false, onCloseMobile }: AdminSidebarProps) {
  const transactions = useAdminStore((s) => s.transactions)
  const kycQueue = useAdminStore((s) => s.kycQueue)
  const transactionsToReview = transactions.filter((t) => t.status === 'Suspect' || t.status === 'En cours').length
  const kycPending = kycQueue.length

  const badgeValues: Record<string, number> = { transactions: transactionsToReview, kyc: kycPending }

  return (
    <>
      {mobileOpen && (
        <div className="fixed inset-0 z-40 bg-slate-900/50 md:hidden" onClick={onCloseMobile} />
      )}
      <aside
        className={`fixed inset-y-0 left-0 z-50 w-64 shrink-0 flex-col bg-navy-950 text-white transition-transform duration-200 md:static md:z-auto md:flex md:translate-x-0 ${
          mobileOpen ? 'flex translate-x-0' : 'hidden -translate-x-full'
        }`}
      >
      <div className="flex items-center justify-between px-6 py-6">
        <div>
          <p className="text-[15px] font-bold leading-tight">easyExchange</p>
          <p className="text-[10px] font-semibold uppercase tracking-wider text-navy-200">Admin · Back-office</p>
        </div>
        <button onClick={onCloseMobile} className="rounded-full p-1 text-navy-200 hover:text-white md:hidden">
          <X className="h-5 w-5" />
        </button>
      </div>

      <nav className="flex-1 space-y-6 overflow-y-auto px-3 pb-4">
        {adminNavSections.map((section, idx) => (
          <div key={idx}>
            {section.title && (
              <p className="mb-2 px-3 text-[11px] font-semibold uppercase tracking-wider text-navy-400">
                {section.title}
              </p>
            )}
            <div className="space-y-1">
              {section.items.map((item) => (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.to === '/admin'}
                  onClick={onCloseMobile}
                  className={({ isActive }) =>
                    `flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium transition-colors ${
                      isActive ? 'bg-white/10 text-white' : 'text-navy-200 hover:bg-white/5 hover:text-white'
                    }`
                  }
                >
                  <item.icon className="h-[18px] w-[18px]" />
                  <span className="flex-1">{item.label}</span>
                  {item.badgeKey && <CountBadge count={badgeValues[item.badgeKey] ?? 0} />}
                </NavLink>
              ))}
            </div>
          </div>
        ))}
      </nav>

      <NavLink to="/dashboard" className="flex items-center gap-2 px-6 py-3 text-xs font-medium text-navy-200 hover:text-white">
        <ArrowLeft className="h-3.5 w-3.5" />
        Retour à l'app client
      </NavLink>

      <div className="flex items-center gap-3 border-t border-white/10 px-4 py-4">
        <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-white/10 text-sm font-semibold">
          {adminProfile.initials}
        </div>
        <div className="min-w-0 flex-1">
          <p className="truncate text-sm font-semibold text-white">{adminProfile.name}</p>
          <p className="truncate text-xs text-navy-200">{adminProfile.role}</p>
        </div>
      </div>
      </aside>
    </>
  )
}
