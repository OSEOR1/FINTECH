import { apiRequest, ApiError } from './apiClient'
import { getAccessToken, getRefreshToken, setAccessToken, clearTokens } from '../auth/tokenStorage'
import { getActiveAccountId } from './activeAccount'
import { refreshRequest } from '../auth/authApi'

interface RequestOptions {
  method?: 'GET' | 'POST' | 'PATCH' | 'PUT' | 'DELETE'
  body?: unknown
  /** Override the account this call acts on. By default every authenticated
   * call carries the currently-selected account (`X-Account-Id`), so a page
   * never has to thread it through — matching the mobile client. */
  accountId?: string | null
}

/**
 * Same as apiRequest, but attaches the current access token and — on a 401 —
 * transparently refreshes it once and retries before giving up. Every
 * authenticated call in the app (wallet, contacts, profile...) goes through
 * this so a stale access token never has to be handled page-by-page.
 */
export async function authorizedRequest<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const token = getAccessToken()
  const accountId = options.accountId !== undefined ? options.accountId : getActiveAccountId()
  try {
    return await apiRequest<T>(path, { ...options, token, accountId })
  } catch (err) {
    if (err instanceof ApiError && err.status === 401) {
      const refresh = getRefreshToken()
      if (refresh) {
        try {
          const { access } = await refreshRequest(refresh)
          setAccessToken(access)
          return await apiRequest<T>(path, { ...options, token: access, accountId })
        } catch {
          clearTokens()
        }
      }
    }
    throw err
  }
}
