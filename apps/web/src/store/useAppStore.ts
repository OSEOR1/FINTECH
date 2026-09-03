import { create } from 'zustand'
import {
  apiBuyPlan,
  apiCreateInvoice,
  apiGenerateApiKey,
  apiInviteTeamMember,
  apiPayInvoice,
  apiRecharge,
  apiRemoveTeamMember,
  apiRevokeApiKey,
  apiToggleSecurity,
  apiTransfer,
  apiUpdateProfile,
  apiWithdraw,
  fetchApiKeys,
  fetchContacts,
  fetchInvoices,
  fetchKycLevels,
  fetchMe,
  fetchOperators,
  fetchTeamMembers,
  fetchTransactions,
} from '../api/walletApi'
import type { ApiKeyItem, Contact, Invoice, KycLevel, NewApiKey, Operator, TeamMember, Transaction, UserProfile } from '../types'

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
  accountType: 'personal',
  companyName: null,
}

interface AppState {
  user: UserProfile
  contacts: Contact[]
  transactions: Transaction[]
  invoices: Invoice[]
  operators: Operator[]
  kycLevels: KycLevel[]
  teamMembers: TeamMember[]
  apiKeys: ApiKeyItem[]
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
  payInvoice: (invoiceId: string, paymentMethod?: string) => Promise<{ ref: string } | undefined>
  addInvoice: (params: { provider: string; category: string; label?: string; amount: number; dueDate: string }) => Promise<void>
  buyPlan: (planId: string) => Promise<{ ref: string } | undefined>
  toggleSecurity: (key: 'pinEnabled' | 'twoFaEnabled' | 'notificationsEnabled') => Promise<void>
  updateProfile: (partial: Partial<Pick<UserProfile, 'name' | 'email' | 'phone' | 'language'>>) => Promise<void>
  inviteTeamMember: (params: { name: string; email: string; role: string }) => Promise<void>
  removeTeamMember: (id: string) => Promise<void>
  generateApiKey: (label: string) => Promise<NewApiKey>
  revokeApiKey: (id: string) => Promise<void>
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
  teamMembers: [],
  apiKeys: [],
  toasts: [],

  loadAll: async () => {
    const [user, contacts, transactions, invoices, operators, kycLevels, teamMembers, apiKeys] = await Promise.all([
      fetchMe(),
      fetchContacts(),
      fetchTransactions(),
      fetchInvoices(),
      fetchOperators(),
      fetchKycLevels(),
      fetchTeamMembers(),
      fetchApiKeys(),
    ])
    set({ user, contacts, transactions, invoices, operators, kycLevels, teamMembers, apiKeys })
  },

  reset: () => {
    set({
      user: emptyUser,
      contacts: [],
      transactions: [],
      invoices: [],
      operators: [],
      kycLevels: [],
      teamMembers: [],
      apiKeys: [],
      toasts: [],
    })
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

  payInvoice: async (invoiceId, paymentMethod) => {
    const { ref, user, transaction } = await apiPayInvoice(invoiceId, paymentMethod)
    set((state) => ({
      user,
      invoices: state.invoices.map((i) => (i.id === invoiceId ? { ...i, status: 'paid' } : i)),
      transactions: [transaction, ...state.transactions],
    }))
    get().pushToast({ title: 'Facture payée', description: transaction.label, tone: 'success' })
    return { ref }
  },

  addInvoice: async (params) => {
    const invoice = await apiCreateInvoice(params)
    set((state) => ({ invoices: [invoice, ...state.invoices] }))
    get().pushToast({ title: 'Facture ajoutée', description: invoice.label, tone: 'success' })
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

  inviteTeamMember: async ({ name, email, role }) => {
    const member = await apiInviteTeamMember({ name, email, role })
    set((state) => ({ teamMembers: [member, ...state.teamMembers] }))
    get().pushToast({ title: 'Invitation envoyée', description: `${name} a été ajouté(e) à l'équipe`, tone: 'success' })
  },

  removeTeamMember: async (id) => {
    await apiRemoveTeamMember(id)
    set((state) => ({ teamMembers: state.teamMembers.filter((m) => m.id !== id) }))
    get().pushToast({ title: 'Membre retiré', tone: 'info' })
  },

  generateApiKey: async (label) => {
    const key = await apiGenerateApiKey(label)
    // Only the returned object (read by the caller to show the "copy it
    // now" dialog) carries the plaintext value — the copy kept in ongoing
    // app state stays masked, like every other key fetched from the API.
    const { id, label: keyLabel, masked, active, createdAt } = key
    set((state) => ({ apiKeys: [{ id, label: keyLabel, masked, active, createdAt }, ...state.apiKeys] }))
    get().pushToast({ title: 'Clé générée', description: 'Copiez-la maintenant, elle ne sera plus affichée', tone: 'success' })
    return key
  },

  revokeApiKey: async (id) => {
    await apiRevokeApiKey(id)
    set((state) => ({ apiKeys: state.apiKeys.filter((k) => k.id !== id) }))
    get().pushToast({ title: 'Clé révoquée', tone: 'info' })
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
