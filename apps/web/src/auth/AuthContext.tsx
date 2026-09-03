import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { ApiError } from '../lib/apiClient'
import { apiDeleteAccount } from '../api/walletApi'
import { useAppStore } from '../store/useAppStore'
import { clearTokens, getAccessToken, getRefreshToken, setTokens } from './tokenStorage'
import { loginRequest, registerRequest, type LoginPayload, type RegisterPayload } from './authApi'

type AuthStatus = 'loading' | 'authenticated' | 'unauthenticated'

interface AuthContextValue {
  status: AuthStatus
  login: (payload: LoginPayload) => Promise<void>
  register: (payload: RegisterPayload) => Promise<void>
  logout: () => void
  deleteAccount: (password: string) => Promise<void>
}

const AuthContext = createContext<AuthContextValue | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<AuthStatus>('loading')
  const loadAll = useAppStore((s) => s.loadAll)
  const resetStore = useAppStore((s) => s.reset)

  useEffect(() => {
    async function bootstrap() {
      if (!getAccessToken() || !getRefreshToken()) {
        setStatus('unauthenticated')
        return
      }
      try {
        // authorizedRequest transparently refreshes an expired access token
        // once and retries, so a single failure here means the session is
        // truly gone.
        await loadAll()
        setStatus('authenticated')
      } catch {
        clearTokens()
        setStatus('unauthenticated')
      }
    }
    bootstrap()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  const value = useMemo<AuthContextValue>(
    () => ({
      status,
      async login(payload) {
        const tokens = await loginRequest(payload)
        setTokens(tokens.access, tokens.refresh)
        await loadAll()
        setStatus('authenticated')
      },
      async register(payload) {
        const tokens = await registerRequest(payload)
        setTokens(tokens.access, tokens.refresh)
        await loadAll()
        setStatus('authenticated')
      },
      logout() {
        clearTokens()
        resetStore()
        setStatus('unauthenticated')
      },
      async deleteAccount(password) {
        await apiDeleteAccount(password)
        clearTokens()
        resetStore()
        setStatus('unauthenticated')
      },
    }),
    [status, loadAll, resetStore],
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
