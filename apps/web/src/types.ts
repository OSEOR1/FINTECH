export type TransactionKind =
  | 'recharge'
  | 'transfer_out'
  | 'transfer_in'
  | 'bill'
  | 'withdrawal'
  | 'credit'
  /** Money moved between two of the user's own accounts/jars. The backend
   * hides these from the history by default, so one rarely reaches the UI. */
  | 'move'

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

/** A pocket money can sit in. `main` is the account created with the user
 * (exactly one). `sub` is a second addressable account with its own number.
 * `jar` ("caisse") is a savings envelope inside the user's money — no number,
 * only reachable by an internal move. Mirrors the backend `AccountKind`. */
export type AccountKind = 'main' | 'sub' | 'jar'

export interface Account {
  id: string
  kind: AccountKind
  label: string
  /** Null for a jar. */
  accountNumber: string | null
  balance: number
  /** Jars only — the savings goal behind the progress bar. */
  targetAmount: number | null
  colorKey: string
  iconKey: string
  archived: boolean
  /** True when money can arrive from outside easyExchange (main + sub). */
  addressable: boolean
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
