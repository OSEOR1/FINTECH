export type TransactionKind =
  | 'recharge'
  | 'transfer_out'
  | 'transfer_in'
  | 'bill'
  | 'withdrawal'
  | 'credit'

export type TransactionStatus = 'Validé' | 'En cours' | 'Suspect' | 'Payé' | 'Échoué'

export interface Transaction {
  id: string
  kind: TransactionKind
  label: string
  meta: string
  amount: number
  status: TransactionStatus
  ref: string
  timestamp: number
}

export interface Contact {
  id: string
  name: string
  phone: string
  accountRef: string
  initials: string
}

export type InvoiceStatus = 'due' | 'paid'

export interface Invoice {
  id: string
  provider: string
  category: string
  label: string
  amount: number
  dueDate: string
  status: InvoiceStatus
  ref: string
  color: string
}

export interface CreditPlan {
  id: string
  label: string
  price: number
  detail: string
}

export interface Operator {
  id: string
  name: string
  color: string
  textColor: string
  plans: CreditPlan[]
}

export interface QuickService {
  id: string
  name: string
  code: string
  color: string
  textColor: string
}

export type KycLevelStatus = 'verified' | 'active' | 'incomplete'

export interface KycLevel {
  level: number
  title: string
  detail: string
  status: KycLevelStatus
}

export type AccountType = 'personal' | 'business'

export interface UserProfile {
  name: string
  initials: string
  phone: string
  email: string
  accountNumber: string
  levelLabel: string
  balance: number
  verified: boolean
  pinEnabled: boolean
  twoFaEnabled: boolean
  notificationsEnabled: boolean
  language: string
  accountType: AccountType
  companyName: string | null
}

export type TeamMemberStatus = 'invited' | 'active'

export interface TeamMember {
  id: string
  name: string
  email: string
  role: string
  initials: string
  status: TeamMemberStatus
  createdAt: number
}

export interface ApiKeyItem {
  id: string
  label: string
  masked: string
  active: boolean
  createdAt: number
}

export interface NewApiKey extends ApiKeyItem {
  /** The full plaintext value — only ever present right after creation. */
  value: string
}
