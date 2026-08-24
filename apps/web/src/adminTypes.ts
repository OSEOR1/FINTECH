import type { TransactionStatus } from './types'

export type AdminUserStatus = 'active' | 'suspended'
export type KycDocType = 'CNI scannée' | 'Passeport' | 'Justif. domicile'
export type KycSubmissionStatus = 'pending' | 'approved' | 'rejected'
export type ApiPartnerStatus = 'active' | 'revoked'

export interface AdminUser {
  id: string
  name: string
  initials: string
  phone: string
  email: string
  joinDate: string
  kycLevel: 1 | 2 | 3
  status: AdminUserStatus
  balance: number
}

export type AdminTransactionKind = 'recharge' | 'transfer' | 'bill' | 'withdrawal'

export interface AdminTransaction {
  id: string
  kind: AdminTransactionKind
  label: string
  meta: string
  amount: number
  status: TransactionStatus
  ref: string
  timestamp: number
}

export interface KycSubmission {
  id: string
  name: string
  initials: string
  submittedDate: string
  docType: KycDocType
  status: KycSubmissionStatus
}

export interface ApiPartner {
  id: string
  name: string
  keyMasked: string
  webhookUrl: string
  status: ApiPartnerStatus
  createdAt: string
}

export interface AuditEntry {
  id: string
  timestamp: number
  actor: string
  action: string
  detail: string
}

export interface DailyVolumePoint {
  day: number
  amount: number
}

export interface SystemSettings {
  transferFee: number
  withdrawalFee: number
  dailyTransferLimit: number
  level2DailyLimit: number
  maintenanceMode: boolean
}
