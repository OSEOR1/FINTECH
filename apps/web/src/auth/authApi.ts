import { apiRequest } from '../lib/apiClient'

export interface AuthUser {
  id: number
  name: string
  initials: string
  email: string
  phone: string
  account_number: string
  level_label: string
  balance: string
  verified: boolean
  pin_enabled: boolean
  two_fa_enabled: boolean
  notifications_enabled: boolean
  language: string
}

export interface RegisterPayload {
  name: string
  email: string
  phone: string
  password: string
}

export interface LoginPayload {
  email: string
  password: string
}

interface TokenPair {
  access: string
  refresh: string
}

export async function registerRequest(payload: RegisterPayload): Promise<TokenPair & { user: AuthUser }> {
  return apiRequest('/auth/register/', { method: 'POST', body: payload })
}

export async function loginRequest(payload: LoginPayload): Promise<TokenPair> {
  return apiRequest('/auth/token/', { method: 'POST', body: payload })
}

export async function refreshRequest(refresh: string): Promise<{ access: string }> {
  return apiRequest('/auth/token/refresh/', { method: 'POST', body: { refresh } })
}

export async function meRequest(accessToken: string): Promise<AuthUser> {
  return apiRequest('/auth/me/', { token: accessToken })
}
