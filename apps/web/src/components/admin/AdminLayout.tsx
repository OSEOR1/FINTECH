import { Outlet } from 'react-router-dom'
import AdminSidebar from './AdminSidebar'
import AdminToastViewport from './AdminToastViewport'
import { AdminUiProvider, useAdminUi } from './AdminUiContext'

function AdminLayoutInner() {
  const { mobileNavOpen, closeMobileNav } = useAdminUi()
  return (
    <div className="flex min-h-screen bg-slate-100">
      <AdminSidebar mobileOpen={mobileNavOpen} onCloseMobile={closeMobileNav} />
      <div className="flex min-w-0 flex-1 flex-col">
        <Outlet />
      </div>
      <AdminToastViewport />
    </div>
  )
}

export default function AdminLayout() {
  return (
    <AdminUiProvider>
      <AdminLayoutInner />
    </AdminUiProvider>
  )
}
