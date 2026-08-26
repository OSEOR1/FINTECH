import { NavLink } from 'react-router-dom'
import { Wallet2, ChevronRight } from 'lucide-react'
import { navSections } from '../../config/nav'
import { useAppStore } from '../../store/useAppStore'
import Avatar from '../ui/Avatar'
import { CountBadge } from '../ui/Badge'

export default function Sidebar() {
  const user = useAppStore((s) => s.user)
  const invoiceCount = useAppStore((s) => s.invoices.filter((i) => i.status === 'due').length)

  const badgeValues: Record<string, number> = { invoices: invoiceCount }

  return (
    <aside className="hidden w-64 shrink-0 flex-col border-r border-slate-200 bg-white md:flex">
      <div className="flex items-center gap-2.5 px-6 py-6">
        <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-brand-600 text-white">
          <Wallet2 className="h-5 w-5" />
        </div>
        <div>
          <p className="text-[15px] font-bold leading-tight text-slate-900">easyExchange</p>
          <p className="text-[10px] font-semibold uppercase tracking-wider text-slate-400">Fintech</p>
        </div>
      </div>

      <nav className="flex-1 space-y-6 overflow-y-auto px-3 pb-4">
        {navSections.map((section, idx) => (
          <div key={idx}>
            {section.title && (
              <p className="mb-2 px-3 text-[11px] font-semibold uppercase tracking-wider text-slate-400">
                {section.title}
              </p>
            )}
            <div className="space-y-1">
              {section.items.map((item) => (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.to === '/dashboard'}
                  className={({ isActive }) =>
                    `flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium transition-colors ${
                      isActive ? 'bg-brand-50 text-brand-700' : 'text-slate-600 hover:bg-slate-50'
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

      <NavLink
        to="/parametres"
        className="flex items-center gap-3 border-t border-slate-100 px-4 py-4 hover:bg-slate-50"
      >
        <Avatar initials={user.initials} tone="brand" />
        <div className="min-w-0 flex-1">
          <p className="truncate text-sm font-semibold text-slate-900">{user.name}</p>
          <p className="truncate text-xs text-slate-400">{user.levelLabel}</p>
        </div>
        <ChevronRight className="h-4 w-4 text-slate-300" />
      </NavLink>
    </aside>
  )
}
