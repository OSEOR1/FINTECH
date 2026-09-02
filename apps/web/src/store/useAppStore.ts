import { create } from 'zustand'
import {
  apiBuyPlan,
  apiPayInvoice,
  apiRecharge,
  apiToggleSecurity,
  apiTransfer,
  apiUpdateProfile,
  apiWithdraw,
  fetchContacts,
  fetchInvoices,
  fetchKycLevels,
  fetchMe,
  fetchOperators,
  fetchTransactions,
} from '../api/walletApi'
import type { Contact, Invoice, KycLevel, Operator, Transaction, UserProfile } from '../types'

interface ToastMessage {
  id: string
  title: string
  description?: string
  tone: 'success' | 'error' | 'info'
}

const emptyUser: UserProfile = {
  name: '',
  initials: '',
  phone: '',
  email: '',
  accountNumber: '',
  levelLabel: '',
  balance: 0,
  verified: false,
  pinEnabled: true,
  twoFaEnabled: true,
  notificationsEnabled: true,
  language: 'Français',
}

interface AppState {
  user: UserProfile
  contacts: Contact[]
  transactions: Transaction[]
  invoices: Invoice[]
  operators: Operator[]
  kycLevels: KycLevel[]
  toasts: ToastMessage[]

  /** Fetches the whole authenticated snapshot from the backend in parallel.
   * Called once after login/register/session-restore by AuthContext. */
  loadAll: () => Promise<void>
  /** Clears everything back to its pre-login shape (called on logout). */
  reset: () => void

  sendMoney: (params: { phone: string; name?: string; amount: number; motif?: string }) => Promise<{
    ref: string
    total: number
    contact: Contact
  }>
  recharge: (params: { method: string; amount: number }) => Promise<{ ref: string }>
  withdraw: (params: { method: string; amount: number }) => Promise<{ ref: string; total: number }>
  payInvoice: (invoiceId: string) => Promise<{ ref: string } | undefined>
  buyPlan: (planId: string) => Promise<{ ref: string } | undefined>
  toggleSecurity: (key: 'pinEnabled' | 'twoFaEnabled' | 'notificationsEnabled') => Promise<void>
  updateProfile: (partial: Partial<Pick<UserProfile, 'name' | 'email' | 'phone' | 'language'>>) => Promise<void>
  pushToast: (toast: Omit<ToastMessage, 'id'>) => void
  dismissToast: (id: string) => void
}

export const useAppStore = create<AppState>((set, get) => ({
  user: emptyUser,
  contacts: [],
  transactions: [],
  invoices: [],
  operators: [],
  kycLevels: [],
  toasts: [],

  loadAll: async () => {
    const [user, contacts, transactions, invoices, operators, kycLevels] = await Promise.all([
      fetchMe(),
      fetchContacts(),
      fetchTransactions(),
      fetchInvoices(),
      fetchOperators(),
      fetchKycLevels(),
    ])
    set({ user, contacts, transactions, invoices, operators, kycLevels })
  },

  reset: () => {
    set({ user: emptyUser, contacts: [], transactions: [], invoices: [], operators: [], kycLevels: [], toasts: [] })
  },

  sendMoney: async ({ phone, name, amount, motif }) => {
    const { ref, total, contact, user, transaction } = await apiTransfer({ phone, name, amount, motif })
    set((state) => ({
      user,
      contacts: contact && !state.contacts.some((c) => c.id === contact.id) ? [contact, ...state.contacts] : state.contacts,
      transactions: [transaction, ...state.transactions],
    }))
    get().pushToast({
      title: 'Transfert effectué',
      description: contact ? `${contact.name} a été notifié instantanément` : undefined,
      tone: 'success',
    })
    return { ref, total: total ?? amount, contact: contact! }
  },

  recharge: async ({ method, amount }) => {
    const { ref, user, transaction } = await apiRecharge({ method, amount })
    set((state) => ({ user, transactions: [transaction, ...state.transactions] }))
    get().pushToast({ title: 'Recharge réussie', description: `+${amount.toLocaleString('fr-FR')} FCFA crédités`, tone: 'success' })
    return { ref }
  },

  withdraw: async ({ method, amount }) => {
    const { ref, total, user, transaction } = await apiWithdraw({ method, amount })
    set((state) => ({ user, transactions: [transaction, ...state.transactions] }))
    get().pushToast({ title: 'Retrait effectué', description: `${amount.toLocaleString('fr-FR')} FCFA envoyés vers ${method}`, tone: 'success' })
    return { ref, total: total ?? amount }
  },

  payInvoice: async (invoiceId) => {
    const { ref, user, transaction } = await apiPayInvoice(invoiceId)
    set((state) => ({
      user,
      invoices: state.invoices.map((i) => (i.id === invoiceId ? { ...i, status: 'paid' } : i)),
      transactions: [transaction, ...state.transactions],
    }))
    get().pushToast({ title: 'Facture payée', description: transaction.label, tone: 'success' })
    return { ref }
  },

  buyPlan: async (planId) => {
    const { ref, user, transaction } = await apiBuyPlan(planId)
    set((state) => ({ user, transactions: [transaction, ...state.transactions] }))
    get().pushToast({ title: 'Achat effectué', description: transaction.label, tone: 'success' })
    return { ref }
  },

  toggleSecurity: async (key) => {
    const user = await apiToggleSecurity(key)
    set({ user })
  },

  updateProfile: async (partial) => {
    const user = await apiUpdateProfile(partial)
    set({ user })
    get().pushToast({ title: 'Profil mis à jour', tone: 'success' })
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
