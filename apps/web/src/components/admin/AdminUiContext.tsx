import { createContext, useContext, useState, type ReactNode } from 'react'

interface AdminUiContextValue {
  mobileNavOpen: boolean
  openMobileNav: () => void
  closeMobileNav: () => void
}

const AdminUiContext = createContext<AdminUiContextValue | null>(null)

export function AdminUiProvider({ children }: { children: ReactNode }) {
  const [mobileNavOpen, setMobileNavOpen] = useState(false)
  return (
    <AdminUiContext.Provider
      value={{
        mobileNavOpen,
        openMobileNav: () => setMobileNavOpen(true),
        closeMobileNav: () => setMobileNavOpen(false),
      }}
    >
      {children}
    </AdminUiContext.Provider>
  )
}

export function useAdminUi() {
  const ctx = useContext(AdminUiContext)
  if (!ctx) throw new Error('useAdminUi must be used within AdminUiProvider')
  return ctx
}
