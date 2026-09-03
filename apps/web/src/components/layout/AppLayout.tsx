import { Outlet } from 'react-router-dom'
import Sidebar from './Sidebar'
import MobileNav from './MobileNav'
import ToastViewport from '../ui/ToastViewport'
import { I18nProvider } from '../../i18n/I18nContext'

export default function AppLayout() {
  return (
    <I18nProvider>
      <div className="flex min-h-screen bg-slate-100">
        <Sidebar />
        <div className="flex min-w-0 flex-1 flex-col pb-16 md:pb-0">
          <Outlet />
        </div>
        <MobileNav />
        <ToastViewport />
      </div>
    </I18nProvider>
  )
}
