import { create } from 'zustand'
import {
  apiBuyPlan,
  apiCreateInvoice,
  apiGenerateApiKey,
  apiGetPinStatus,
  apiInviteTeamMember,
  apiPayInvoice,
  apiRecharge,
  apiRemoveTeamMember,
  apiRevokeApiKey,
  apiSetPin,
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
  /** Whether a real transaction PIN has ever been set on the server —
   * distinct from `user.pinEnabled` (whether the check is switched on at
   * all). Drives ConfirmPinModal: enabled-but-not-set means "ask the user
   * to create one" instead of "ask them to enter it". */
  pinSet: boolean

  /** Fetches the whole authenticated snapshot from the backend in parallel.
   * Called once after login/register/session-restore by AuthContext. */
  loadAll: () => Promise<void>
  /** Clears everything back to its pre-login shape (called on logout). */
  reset: () => void

  sendMoney: (params: { phone: string; name?: string; amount: number; motif?: string; pin?: string }) => Promise<{
    ref: string
    total: number
    contact: Contact
  }>
  recharge: (params: { method: string; amount: number; pin?: string }) => Promise<{ ref: string }>
  withdraw: (params: { method: string; amount: number; pin?: string }) => Promise<{ ref: string; total: number }>
  payInvoice: (invoiceId: string, paymentMethod?: string, pin?: string) => Promise<{ ref: string } | undefined>
  addInvoice: (params: { provider: string; category: string; label?: string; amount: number; dueDate: string }) => Promise<void>
  buyPlan: (planId: string, pin?: string) => Promise<{ ref: string } | undefined>
  toggleSecurity: (key: 'pinEnabled' | 'twoFaEnabled' | 'notificationsEnabled') => Promise<void>
  /** Sets or changes the transaction PIN — guarded by the account password. */
  setPin: (password: string, pin: string) => Promise<void>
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
  pinSet: false,

  loadAll: async () => {
    const [user, contacts, transactions, invoices, operators, kycLevels, teamMembers, apiKeys, pinStatus] = await Promise.all([
      fetchMe(),
      fetchContacts(),
      fetchTransactions(),
      fetchInvoices(),
      fetchOperators(),
      fetchKycLevels(),
      fetchTeamMembers(),
      fetchApiKeys(),
      apiGetPinStatus(),
    ])
    set({ user, contacts, transactions, invoices, operators, kycLevels, teamMembers, apiKeys, pinSet: pinStatus.pinSet })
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
      pinSet: false,
    })
  },

  sendMoney: async ({ phone, name, amount, motif, pin }) => {
    const { ref, total, contact, user, transaction } = await apiTransfer({ phone, name, amount, motif, pin })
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

  recharge: async ({ method, amount, pin }) => {
    const { ref, user, transaction } = await apiRecharge({ method, amount, pin })
    set((state) => ({ user, transactions: [transaction, ...state.transactions] }))
    get().pushToast({ title: 'Recharge réussie', description: `+${amount.toLocaleString('fr-FR')} FCFA crédités`, tone: 'success' })
    return { ref }
  },

  withdraw: async ({ method, amount, pin }) => {
    const { ref, total, user, transaction } = await apiWithdraw({ method, amount, pin })
    set((state) => ({ user, transactions: [transaction, ...state.transactions] }))
    get().pushToast({ title: 'Retrait effectué', description: `${amount.toLocaleString('fr-FR')} FCFA envoyés vers ${method}`, tone: 'success' })
    return { ref, total: total ?? amount }
  },

  payInvoice: async (invoiceId, paymentMethod, pin) => {
    const { ref, user, transaction } = await apiPayInvoice(invoiceId, paymentMethod, pin)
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

  buyPlan: async (planId, pin) => {
    const { ref, user, transaction } = await apiBuyPlan(planId, pin)
    set((state) => ({ user, transactions: [transaction, ...state.transactions] }))
    get().pushToast({ title: 'Achat effectué', description: transaction.label, tone: 'success' })
    return { ref }
  },

  toggleSecurity: async (key) => {
    const user = await apiToggleSecurity(key)
    set({ user })
  },

  setPin: async (password, pin) => {
    const { pinSet } = await apiSetPin(password, pin)
    set({ pinSet })
    get().pushToast({ title: 'Code PIN enregistré', tone: 'success' })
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
