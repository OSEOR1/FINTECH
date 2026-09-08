import { authorizedRequest } from '../lib/authorizedRequest'
import { colorKeyClasses } from '../lib/colorKey'
import type {
  ApiKeyItem,
  Contact,
  CreditPlan,
  Invoice,
  KycLevel,
  NewApiKey,
  Operator,
  TeamMember,
  Transaction,
  TransactionKind,
  TransactionStatus,
  UserProfile,
} from '../types'

// --- Raw shapes returned by the Spring Boot API (snake_case JSON) ---

interface ApiUser {
  id: number
  name: string
  initials: string
  email: string
  phone: string
  account_number: string
  level_label: string
  kyc_level: number
  balance: string
  verified: boolean
  pin_enabled: boolean
  two_fa_enabled: boolean
  notifications_enabled: boolean
  language: string
  account_type: 'personal' | 'business'
  company_name: string | null
}

interface ApiContact {
  id: number
  name: string
  phone: string
  account_ref: string
  initials: string
}

interface ApiTransaction {
  id: number
  kind: string
  label: string
  meta: string
  amount: string
  status: string
  ref: string
  created_at: string
}

interface ApiInvoice {
  id: number
  provider: string
  category: string
  label: string
  amount: string
  due_date: string
  status: 'due' | 'paid'
  ref: string
  color_key: string
}

interface ApiCreditPlan {
  id: number
  label: string
  price: string
  detail: string
}

interface ApiOperator {
  id: number
  slug: string
  name: string
  color_key: string
  plans: ApiCreditPlan[]
}

interface ApiKycLevel {
  level: number
  title: string
  detail: string
  status: 'verified' | 'active' | 'incomplete'
}

interface ApiTeamMember {
  id: number
  name: string
  email: string
  role: string
  initials: string
  status: 'invited' | 'active'
  created_at: string
}

interface ApiKey {
  id: number
  label: string
  masked: string
  active: boolean
  created_at: string
}

interface ApiKeyCreated {
  id: number
  label: string
  value: string
  created_at: string
}

interface ApiActionResult {
  ref: string
  total?: string
  contact?: ApiContact
  user: ApiUser
  transaction: ApiTransaction
}

// --- Mappers: API shape -> the shapes the UI already renders ---

const STATUS_MAP: Record<string, TransactionStatus> = {
  valide: 'Validé',
  en_cours: 'En cours',
  suspect: 'Suspect',
  paye: 'Payé',
  echoue: 'Échoué',
}

export function mapUser(u: ApiUser): UserProfile {
  return {
    name: u.name,
    initials: u.initials,
    phone: u.phone,
    email: u.email,
    accountNumber: u.account_number,
    levelLabel: u.level_label,
    balance: Number(u.balance),
    verified: u.verified,
    pinEnabled: u.pin_enabled,
    twoFaEnabled: u.two_fa_enabled,
    notificationsEnabled: u.notifications_enabled,
    language: u.language,
    accountType: u.account_type,
    companyName: u.company_name,
  }
}

function mapTeamMember(t: ApiTeamMember): TeamMember {
  return {
    id: String(t.id),
    name: t.name,
    email: t.email,
    role: t.role,
    initials: t.initials,
    status: t.status,
    createdAt: new Date(t.created_at).getTime(),
  }
}

function mapApiKey(k: ApiKey): ApiKeyItem {
  return { id: String(k.id), label: k.label, masked: k.masked, active: k.active, createdAt: new Date(k.created_at).getTime() }
}

function mapNewApiKey(k: ApiKeyCreated): NewApiKey {
  // The full value is only ever exposed transiently by the caller (to show
  // the "copy it now" dialog) — the record pushed into ongoing app state
  // must carry the same masked form the backend would return on a refetch,
  // never the plaintext key.
  const masked = `ex_live_••••••••••••${k.value.slice(-4)}`
  return { id: String(k.id), label: k.label, masked, active: true, createdAt: new Date(k.created_at).getTime(), value: k.value }
}

function mapContact(c: ApiContact): Contact {
  return { id: String(c.id), name: c.name, phone: c.phone, accountRef: c.account_ref, initials: c.initials }
}

function mapTransaction(t: ApiTransaction): Transaction {
  return {
    id: String(t.id),
    kind: t.kind as TransactionKind,
    label: t.label,
    meta: t.meta,
    amount: Number(t.amount),
    status: STATUS_MAP[t.status] ?? 'Validé',
    ref: t.ref,
    timestamp: new Date(t.created_at).getTime(),
  }
}

function mapInvoice(i: ApiInvoice): Invoice {
  const { bg, text } = colorKeyClasses(i.color_key)
  return {
    id: String(i.id),
    provider: i.provider,
    category: i.category,
    label: i.label,
    amount: Number(i.amount),
    dueDate: i.due_date,
    status: i.status,
    ref: i.ref,
    color: `${bg} ${text}`,
  }
}

function mapPlan(p: ApiCreditPlan): CreditPlan {
  return { id: String(p.id), label: p.label, price: Number(p.price), detail: p.detail }
}

function mapOperator(o: ApiOperator): Operator {
  const { bg, text } = colorKeyClasses(o.color_key)
  // The slug (not the numeric DB id) is used as the UI id: it's what the
  // credit page badges ("TO", "MO"...) are derived from, and unlike the
  // plan id it never needs to be sent back to the API.
  return { id: o.slug, name: o.name, color: bg, textColor: text, plans: o.plans.map(mapPlan) }
}

function mapKycLevel(k: ApiKycLevel): KycLevel {
  return { level: k.level, title: k.title, detail: k.detail, status: k.status }
}

// --- Reads ---

export async function fetchMe(): Promise<UserProfile> {
  return mapUser(await authorizedRequest<ApiUser>('/auth/me/'))
}

export async function fetchContacts(): Promise<Contact[]> {
  const data = await authorizedRequest<ApiContact[]>('/contacts/')
  return data.map(mapContact)
}

export async function fetchTransactions(): Promise<Transaction[]> {
  const data = await authorizedRequest<ApiTransaction[]>('/transactions/')
  return data.map(mapTransaction)
}

export async function fetchInvoices(): Promise<Invoice[]> {
  const data = await authorizedRequest<ApiInvoice[]>('/invoices/')
  return data.map(mapInvoice)
}

export async function apiCreateInvoice(params: {
  provider: string
  category: string
  label?: string
  amount: number
  dueDate: string
}): Promise<Invoice> {
  const result = await authorizedRequest<ApiInvoice>('/invoices/', {
    method: 'POST',
    body: {
      provider: params.provider,
      category: params.category,
      label: params.label,
      amount: String(params.amount),
      due_date: params.dueDate,
    },
  })
  return mapInvoice(result)
}

export async function fetchOperators(): Promise<Operator[]> {
  const data = await authorizedRequest<ApiOperator[]>('/operators/')
  return data.map(mapOperator)
}

export async function fetchKycLevels(): Promise<KycLevel[]> {
  const data = await authorizedRequest<ApiKycLevel[]>('/kyc-levels/')
  return data.map(mapKycLevel)
}

// --- Mutations ---

interface ActionResult {
  ref: string
  total?: number
  contact?: Contact
  user: UserProfile
  transaction: Transaction
}

function mapActionResult(r: ApiActionResult): ActionResult {
  return {
    ref: r.ref,
    total: r.total !== undefined ? Number(r.total) : undefined,
    contact: r.contact ? mapContact(r.contact) : undefined,
    user: mapUser(r.user),
    transaction: mapTransaction(r.transaction),
  }
}

export async function apiTransfer(params: {
  phone: string
  name?: string
  amount: number
  motif?: string
  pin?: string
}): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>('/wallet/transfer/', {
    method: 'POST',
    body: {
      phone: params.phone,
      name: params.name ?? '',
      motif: params.motif ?? '',
      amount: String(params.amount),
      pin: params.pin ?? '',
    },
  })
  return mapActionResult(result)
}

export async function apiRecharge(params: { method: string; amount: number; pin?: string }): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>('/wallet/recharge/', {
    method: 'POST',
    body: { method: params.method, amount: String(params.amount), pin: params.pin ?? '' },
  })
  return mapActionResult(result)
}

export async function apiWithdraw(params: { method: string; amount: number; pin?: string }): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>('/wallet/withdraw/', {
    method: 'POST',
    body: { method: params.method, amount: String(params.amount), pin: params.pin ?? '' },
  })
  return mapActionResult(result)
}

export async function apiPayInvoice(invoiceId: string, paymentMethod?: string, pin?: string): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>(`/invoices/${invoiceId}/pay/`, {
    method: 'POST',
    body: { method: paymentMethod ?? '', pin: pin ?? '' },
  })
  return mapActionResult(result)
}

// --- Transaction PIN ---

interface ApiPinStatus {
  pin_set: boolean
  pin_enabled: boolean
}

export async function apiGetPinStatus(): Promise<{ pinSet: boolean; pinEnabled: boolean }> {
  const result = await authorizedRequest<ApiPinStatus>('/auth/pin/')
  return { pinSet: result.pin_set, pinEnabled: result.pin_enabled }
}

/** Sets or changes the transaction PIN — guarded by the account password. */
export async function apiSetPin(password: string, pin: string): Promise<{ pinSet: boolean; pinEnabled: boolean }> {
  const result = await authorizedRequest<ApiPinStatus>('/auth/pin/', { method: 'POST', body: { password, pin } })
  return { pinSet: result.pin_set, pinEnabled: result.pin_enabled }
}

export async function apiBuyPlan(planId: string, pin?: string): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>(`/plans/${planId}/buy/`, { method: 'POST', body: { pin: pin ?? '' } })
  return mapActionResult(result)
}

const SECURITY_KEY_MAP = {
  pinEnabled: 'pin_enabled',
  twoFaEnabled: 'two_fa_enabled',
  notificationsEnabled: 'notifications_enabled',
} as const

export async function apiToggleSecurity(key: keyof typeof SECURITY_KEY_MAP): Promise<UserProfile> {
  const result = await authorizedRequest<ApiUser>('/auth/toggle-security/', {
    method: 'POST',
    body: { key: SECURITY_KEY_MAP[key] },
  })
  return mapUser(result)
}

export async function apiUpdateProfile(
  partial: Partial<Pick<UserProfile, 'name' | 'email' | 'phone' | 'language'>>,
): Promise<UserProfile> {
  const result = await authorizedRequest<ApiUser>('/auth/me/', { method: 'PATCH', body: partial })
  return mapUser(result)
}

/** Irreversible — wipes the account and everything it owns server-side. */
export async function apiDeleteAccount(password: string): Promise<void> {
  await authorizedRequest<void>('/auth/me/', { method: 'DELETE', body: { password } })
}

// --- Business account: team & API keys ---

export async function fetchTeamMembers(): Promise<TeamMember[]> {
  const data = await authorizedRequest<ApiTeamMember[]>('/team/')
  return data.map(mapTeamMember)
}

export async function apiInviteTeamMember(params: { name: string; email: string; role: string }): Promise<TeamMember> {
  const result = await authorizedRequest<ApiTeamMember>('/team/', { method: 'POST', body: params })
  return mapTeamMember(result)
}

export async function apiRemoveTeamMember(id: string): Promise<void> {
  await authorizedRequest<void>(`/team/${id}`, { method: 'DELETE' })
}

export async function fetchApiKeys(): Promise<ApiKeyItem[]> {
  const data = await authorizedRequest<ApiKey[]>('/api-keys/')
  return data.map(mapApiKey)
}

export async function apiGenerateApiKey(label: string): Promise<NewApiKey> {
  const result = await authorizedRequest<ApiKeyCreated>('/api-keys/', { method: 'POST', body: { label } })
  return mapNewApiKey(result)
}

export async function apiRevokeApiKey(id: string): Promise<void> {
  await authorizedRequest<void>(`/api-keys/${id}`, { method: 'DELETE' })
}
