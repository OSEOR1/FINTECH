import { authorizedRequest } from '../lib/authorizedRequest'
import { colorKeyClasses } from '../lib/colorKey'
import type {
  Contact,
  CreditPlan,
  Invoice,
  KycLevel,
  Operator,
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
  }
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
}): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>('/wallet/transfer/', {
    method: 'POST',
    body: { phone: params.phone, name: params.name ?? '', motif: params.motif ?? '', amount: String(params.amount) },
  })
  return mapActionResult(result)
}

export async function apiRecharge(params: { method: string; amount: number }): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>('/wallet/recharge/', {
    method: 'POST',
    body: { method: params.method, amount: String(params.amount) },
  })
  return mapActionResult(result)
}

export async function apiWithdraw(params: { method: string; amount: number }): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>('/wallet/withdraw/', {
    method: 'POST',
    body: { method: params.method, amount: String(params.amount) },
  })
  return mapActionResult(result)
}

export async function apiPayInvoice(invoiceId: string): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>(`/invoices/${invoiceId}/pay/`, { method: 'POST' })
  return mapActionResult(result)
}

export async function apiBuyPlan(planId: string): Promise<ActionResult> {
  const result = await authorizedRequest<ApiActionResult>(`/plans/${planId}/buy/`, { method: 'POST' })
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
