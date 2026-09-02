import { apiRequest, ApiError } from './apiClient'
import { getAccessToken, getRefreshToken, setAccessToken, clearTokens } from '../auth/tokenStorage'
import { refreshRequest } from '../auth/authApi'

interface RequestOptions {
  method?: 'GET' | 'POST' | 'PATCH' | 'PUT' | 'DELETE'
  body?: unknown
}

/**
 * Same as apiRequest, but attaches the current access token and — on a 401 —
 * transparently refreshes it once and retries before giving up. Every
 * authenticated call in the app (wallet, contacts, profile...) goes through
 * this so a stale access token never has to be handled page-by-page.
 */
export async function authorizedRequest<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const token = getAccessToken()
  try {
    return await apiRequest<T>(path, { ...options, token })
  } catch (err) {
    if (err instanceof ApiError && err.status === 401) {
      const refresh = getRefreshToken()
      if (refresh) {
        try {
          const { access } = await refreshRequest(refresh)
          setAccessToken(access)
          return await apiRequest<T>(path, { ...options, token: access })
        } catch {
          clearTokens()
        }
      }
    }
    throw err
  }
}
