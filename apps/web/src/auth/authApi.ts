import { apiRequest } from '../lib/apiClient'

export interface RegisterPayload {
  name: string
  email: string
  phone: string
  password: string
  accountType?: 'personal' | 'business'
  companyName?: string
}

export interface LoginPayload {
  email: string
  password: string
}

interface TokenPair {
  access: string
  refresh: string
}

/** Registers the account and logs it in — the response also includes the
 * created user, but the store re-fetches the canonical profile via
 * {@link import('../api/walletApi').fetchMe} right after, so it's ignored here. */
export async function registerRequest(payload: RegisterPayload): Promise<TokenPair> {
  return apiRequest('/auth/register/', {
    method: 'POST',
    body: {
      name: payload.name,
      email: payload.email,
      phone: payload.phone,
      password: payload.password,
      account_type: payload.accountType,
      company_name: payload.companyName,
    },
  })
}

export async function loginRequest(payload: LoginPayload): Promise<TokenPair> {
  return apiRequest('/auth/token/', { method: 'POST', body: payload })
}

export async function refreshRequest(refresh: string): Promise<{ access: string }> {
  return apiRequest('/auth/token/refresh/', { method: 'POST', body: { refresh } })
}
