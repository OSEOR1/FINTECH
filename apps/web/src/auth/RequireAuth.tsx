import type { ReactNode } from 'react'
import { Navigate, useLocation } from 'react-router-dom'
import { useAuth } from './AuthContext'
import { useAppStore } from '../store/useAppStore'

const SPINNER = (
  <div className="flex min-h-screen items-center justify-center bg-slate-100">
    <div className="h-8 w-8 animate-spin rounded-full border-2 border-brand-200 border-t-brand-600" />
  </div>
)

export function RequireAuth({ children }: { children: ReactNode }) {
  const { status } = useAuth()
  const location = useLocation()

  if (status === 'loading') return SPINNER
  if (status === 'unauthenticated') return <Navigate to="/connexion" state={{ from: location }} replace />
  return <>{children}</>
}

export function RequireGuest({ children }: { children: ReactNode }) {
  const { status } = useAuth()

  if (status === 'loading') return SPINNER
  if (status === 'authenticated') return <Navigate to="/dashboard" replace />
  return <>{children}</>
}

/** Gates business-only dashboard pages (team, API keys) — a personal
 * account navigating there directly (not via the nav, which already hides
 * these items) is bounced back to the dashboard. */
export function RequireBusiness({ children }: { children: ReactNode }) {
  const accountType = useAppStore((s) => s.user.accountType)
  if (accountType !== 'business') return <Navigate to="/dashboard" replace />
  return <>{children}</>
}
