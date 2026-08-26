import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { ApiError } from '../lib/apiClient'
import { useAppStore } from '../store/useAppStore'
import {
  loginRequest,
  meRequest,
  refreshRequest,
  registerRequest,
  type AuthUser,
  type LoginPayload,
  type RegisterPayload,
} from './authApi'

const ACCESS_KEY = 'ee_access_token'
const REFRESH_KEY = 'ee_refresh_token'

type AuthStatus = 'loading' | 'authenticated' | 'unauthenticated'

interface AuthContextValue {
  status: AuthStatus
  user: AuthUser | null
  login: (payload: LoginPayload) => Promise<void>
  register: (payload: RegisterPayload) => Promise<void>
  logout: () => void
}

const AuthContext = createContext<AuthContextValue | null>(null)

function hydrateStoreIdentity(user: AuthUser) {
  useAppStore.getState().hydrateIdentity({
    name: user.name,
    initials: user.initials,
    email: user.email,
    phone: user.phone,
  })
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<AuthStatus>('loading')
  const [user, setUser] = useState<AuthUser | null>(null)

  useEffect(() => {
    async function bootstrap() {
      const access = localStorage.getItem(ACCESS_KEY)
      const refresh = localStorage.getItem(REFRESH_KEY)
      if (!access || !refresh) {
        setStatus('unauthenticated')
        return
      }
      try {
        const me = await meRequest(access)
        setUser(me)
        hydrateStoreIdentity(me)
        setStatus('authenticated')
      } catch {
        try {
          const { access: newAccess } = await refreshRequest(refresh)
          localStorage.setItem(ACCESS_KEY, newAccess)
          const me = await meRequest(newAccess)
          setUser(me)
          hydrateStoreIdentity(me)
          setStatus('authenticated')
        } catch {
          localStorage.removeItem(ACCESS_KEY)
          localStorage.removeItem(REFRESH_KEY)
          setStatus('unauthenticated')
        }
      }
    }
    bootstrap()
  }, [])

  const value = useMemo<AuthContextValue>(
    () => ({
      status,
      user,
      async login(payload) {
        const tokens = await loginRequest(payload)
        localStorage.setItem(ACCESS_KEY, tokens.access)
        localStorage.setItem(REFRESH_KEY, tokens.refresh)
        const me = await meRequest(tokens.access)
        setUser(me)
        hydrateStoreIdentity(me)
        setStatus('authenticated')
      },
      async register(payload) {
        const result = await registerRequest(payload)
        localStorage.setItem(ACCESS_KEY, result.access)
        localStorage.setItem(REFRESH_KEY, result.refresh)
        setUser(result.user)
        hydrateStoreIdentity(result.user)
        setStatus('authenticated')
      },
      logout() {
        localStorage.removeItem(ACCESS_KEY)
        localStorage.removeItem(REFRESH_KEY)
        setUser(null)
        setStatus('unauthenticated')
      },
    }),
    [status, user],
  )

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

export function useAuth() {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth must be used within AuthProvider')
  return ctx
}

export function isApiError(error: unknown): error is ApiError {
  return error instanceof ApiError
}
