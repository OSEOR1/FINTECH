import { create } from 'zustand'
import {
  initialAdminTransactions,
  initialAdminUsers,
  initialApiPartners,
  initialDailyVolume,
  initialKycQueue,
  initialSystemSettings,
} from '../data/adminMockData'
import type {
  AdminTransaction,
  AdminUser,
  ApiPartner,
  AuditEntry,
  DailyVolumePoint,
  KycSubmission,
  SystemSettings,
} from '../adminTypes'

interface AdminToast {
  id: string
  title: string
  description?: string
  tone: 'success' | 'error' | 'info'
}

interface AdminState {
  users: AdminUser[]
  transactions: AdminTransaction[]
  kycQueue: KycSubmission[]
  apiPartners: ApiPartner[]
  auditLog: AuditEntry[]
  dailyVolume: DailyVolumePoint[]
  settings: SystemSettings
  toasts: AdminToast[]

  approveKyc: (id: string) => void
  rejectKyc: (id: string) => void
  resolveTransaction: (id: string) => void
  toggleUserStatus: (id: string) => void
  toggleApiPartner: (id: string) => void
  regenerateApiKey: (id: string) => void
  updateSettings: (partial: Partial<SystemSettings>) => void
  pushToast: (toast: Omit<AdminToast, 'id'>) => void
  dismissToast: (id: string) => void
  logAction: (action: string, detail: string) => void
}

function genKey(prefix: string) {
  const rand = Math.random().toString(36).slice(2, 10)
  return `${prefix}_••••••••${rand.slice(0, 4)}`
}

export const useAdminStore = create<AdminState>((set, get) => ({
  users: initialAdminUsers,
  transactions: initialAdminTransactions,
  kycQueue: initialKycQueue,
  apiPartners: initialApiPartners,
  auditLog: [
    {
      id: crypto.randomUUID(),
      timestamp: Date.now() - 1000 * 60 * 60 * 5,
      actor: 'Super Admin',
      action: 'Connexion',
      detail: 'Connexion au back-office depuis 197.234.10.2',
    },
  ],
  dailyVolume: initialDailyVolume,
  settings: initialSystemSettings,
  toasts: [],

  logAction: (action, detail) => {
    set((state) => ({
      auditLog: [
        { id: crypto.randomUUID(), timestamp: Date.now(), actor: 'Super Admin', action, detail },
        ...state.auditLog,
      ],
    }))
  },

  approveKyc: (id) => {
    const submission = get().kycQueue.find((k) => k.id === id)
    if (!submission) return
    set((state) => ({ kycQueue: state.kycQueue.filter((k) => k.id !== id) }))
    get().logAction('KYC validé', `Dossier de ${submission.name} approuvé (${submission.docType})`)
    get().pushToast({ title: 'KYC approuvé', description: submission.name, tone: 'success' })
  },

  rejectKyc: (id) => {
    const submission = get().kycQueue.find((k) => k.id === id)
    if (!submission) return
    set((state) => ({ kycQueue: state.kycQueue.filter((k) => k.id !== id) }))
    get().logAction('KYC rejeté', `Dossier de ${submission.name} rejeté (${submission.docType})`)
    get().pushToast({ title: 'KYC rejeté', description: submission.name, tone: 'error' })
  },

  resolveTransaction: (id) => {
    const tx = get().transactions.find((t) => t.id === id)
    if (!tx) return
    set((state) => ({
      transactions: state.transactions.map((t) => (t.id === id ? { ...t, status: 'Validé' } : t)),
    }))
    get().logAction('Transaction résolue', `${tx.label} (${tx.ref}) marquée comme validée`)
    get().pushToast({ title: 'Transaction résolue', description: tx.ref, tone: 'success' })
  },

  toggleUserStatus: (id) => {
    const user = get().users.find((u) => u.id === id)
    if (!user) return
    const nextStatus = user.status === 'active' ? 'suspended' : 'active'
    set((state) => ({
      users: state.users.map((u) => (u.id === id ? { ...u, status: nextStatus } : u)),
    }))
    get().logAction(
      nextStatus === 'suspended' ? 'Utilisateur suspendu' : 'Utilisateur réactivé',
      `${user.name} (${user.phone})`,
    )
    get().pushToast({
      title: nextStatus === 'suspended' ? 'Utilisateur suspendu' : 'Utilisateur réactivé',
      description: user.name,
      tone: nextStatus === 'suspended' ? 'error' : 'success',
    })
  },

  toggleApiPartner: (id) => {
    const partner = get().apiPartners.find((p) => p.id === id)
    if (!partner) return
    const nextStatus = partner.status === 'active' ? 'revoked' : 'active'
    set((state) => ({
      apiPartners: state.apiPartners.map((p) => (p.id === id ? { ...p, status: nextStatus } : p)),
    }))
    get().logAction(nextStatus === 'revoked' ? 'Accès API révoqué' : 'Accès API réactivé', partner.name)
    get().pushToast({ title: nextStatus === 'revoked' ? 'Accès révoqué' : 'Accès réactivé', description: partner.name, tone: 'info' })
  },

  regenerateApiKey: (id) => {
    const partner = get().apiPartners.find((p) => p.id === id)
    if (!partner) return
    const newKey = genKey(partner.keyMasked.startsWith('ex_test') ? 'ex_test' : 'ex_live')
    set((state) => ({
      apiPartners: state.apiPartners.map((p) => (p.id === id ? { ...p, keyMasked: newKey } : p)),
    }))
    get().logAction('Clé API régénérée', partner.name)
    get().pushToast({ title: 'Nouvelle clé générée', description: partner.name, tone: 'success' })
  },

  updateSettings: (partial) => {
    set((state) => ({ settings: { ...state.settings, ...partial } }))
    if ('maintenanceMode' in partial) {
      get().logAction(
        partial.maintenanceMode ? 'Mode maintenance activé' : 'Mode maintenance désactivé',
        'Paramètres système',
      )
    } else {
      get().logAction('Paramètres système modifiés', Object.keys(partial).join(', '))
    }
    get().pushToast({ title: 'Paramètres enregistrés', tone: 'success' })
  },

  pushToast: (toast) => {
    const id = crypto.randomUUID()
    set((state) => ({ toasts: [...state.toasts, { ...toast, id }] }))
    setTimeout(() => get().dismissToast(id), 4000)
  },

  dismissToast: (id) => {
    set((state) => ({ toasts: state.toasts.filter((t) => t.id !== id) }))
  },
}))
