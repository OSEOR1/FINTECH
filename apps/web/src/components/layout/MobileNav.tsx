import { NavLink } from 'react-router-dom'
import { mobileNavItems } from '../../config/nav'
import { useT } from '../../i18n/I18nContext'

export default function MobileNav() {
  const t = useT()
  return (
    <nav className="fixed inset-x-0 bottom-0 z-40 flex border-t border-slate-200 bg-white md:hidden">
      {mobileNavItems.map((item) => (
        <NavLink
          key={item.to}
          to={item.to}
          end={item.to === '/dashboard'}
          className={({ isActive }) =>
            `flex flex-1 flex-col items-center gap-1 py-2.5 text-[11px] font-medium ${
              isActive ? 'text-brand-600' : 'text-slate-400'
            }`
          }
        >
          <item.icon className="h-5 w-5" />
          {t(item.label)}
        </NavLink>
      ))}
    </nav>
  )
}
