import { create } from 'zustand'
import {
  apiBuyPlan,
  apiCloseAccount,
  apiCreateAccount,
  apiCreateInvoice,
  apiGenerateApiKey,
  apiGetPinStatus,
  apiInviteTeamMember,
  apiMoveBetweenAccounts,
  apiPayInvoice,
  apiRecharge,
  apiRemoveTeamMember,
  apiRevokeApiKey,
  apiSetPin,
  apiToggleSecurity,
  apiTransfer,
  apiUpdateAccount,
  apiUpdateProfile,
  apiWithdraw,
  fetchAccounts,
  fetchApiKeys,
  fetchContacts,
  fetchInvoices,
  fetchKycLevels,
  fetchMe,
  fetchOperators,
  fetchTeamMembers,
  fetchTransactions,
} from '../api/walletApi'
import { getActiveAccountId, setActiveAccountId } from '../lib/activeAccount'
import type {
  Account,
  ApiKeyItem,
  Contact,
  Invoice,
  KycLevel,
  NewApiKey,
  Operator,
  TeamMember,
  Transaction,
  UserProfile,
} from '../types'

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
  /** Every pocket the user owns: main account, sub-accounts, jars. */
  accounts: Account[]
  /** Which account money-moving actions target right now. `null` means the
   * main account. Mirrored into `X-Account-Id` on every request. */
  activeAccountId: string | null

  /** Fetches the whole authenticated snapshot from the backend in parallel.
   * Called once after login/register/session-restore by AuthContext. */
  loadAll: () => Promise<void>
  /** Clears everything back to its pre-login shape (called on logout). */
  reset: () => void

  /** Re-pull just the accounts list (after a money-moving op changed a balance). */
  refreshAccounts: () => Promise<void>
  /** Switch which account the app acts as. `null` = main account. */
  setActiveAccount: (id: string | null) => void
  createAccount: (params: { kind: 'sub' | 'jar'; label: string; targetAmount?: number | null }) => Promise<void>
  renameAccount: (id: string, label: string) => Promise<void>
  setJarTarget: (id: string, targetAmount: number | null) => Promise<void>
  closeAccount: (id: string) => Promise<void>
  moveBetweenAccounts: (params: { fromAccountId: string; toAccountId: string; amount: number }) => Promise<{ ref: string }>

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
  accounts: [],
  activeAccountId: getActiveAccountId(),

  loadAll: async () => {
    const [user, contacts, transactions, invoices, operators, kycLevels, teamMembers, apiKeys, pinStatus, accounts] =
      await Promise.all([
        fetchMe(),
        fetchContacts(),
        fetchTransactions(),
        fetchInvoices(),
        fetchOperators(),
        fetchKycLevels(),
        fetchTeamMembers(),
        fetchApiKeys(),
        apiGetPinStatus(),
        fetchAccounts(),
      ])
    // Drop a remembered active account that no longer exists or has been
    // closed — otherwise every request would carry a dead X-Account-Id.
    const stored = getActiveAccountId()
    const stillValid = stored && accounts.some((a) => a.id === stored && !a.archived && a.kind !== 'jar')
    if (!stillValid && stored) setActiveAccountId(null)
    set({
      user,
      contacts,
      transactions,
      invoices,
      operators,
      kycLevels,
      teamMembers,
      apiKeys,
      pinSet: pinStatus.pinSet,
      accounts,
      activeAccountId: stillValid ? stored : null,
    })
  },

  reset: () => {
    setActiveAccountId(null)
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
      accounts: [],
      activeAccountId: null,
    })
  },

  refreshAccounts: async () => {
    try {
      set({ accounts: await fetchAccounts() })
    } catch {
      // A stale balance in the switcher is a cosmetic problem, not worth
      // surfacing an error toast over — the next full load will fix it.
    }
  },

  setActiveAccount: (id) => {
    setActiveAccountId(id)
    set({ activeAccountId: id })
  },

  createAccount: async ({ kind, label, targetAmount }) => {
    const account = await apiCreateAccount({ kind, label, targetAmount })
    set((state) => ({ accounts: [account, ...state.accounts] }))
    get().pushToast({
      title: kind === 'jar' ? 'Caisse créée' : 'Compte ouvert',
      description: account.label,
      tone: 'success',
    })
  },

  renameAccount: async (id, label) => {
    const account = await apiUpdateAccount(id, { label })
    set((state) => ({ accounts: state.accounts.map((a) => (a.id === id ? account : a)) }))
  },

  setJarTarget: async (id, targetAmount) => {
    const account = await apiUpdateAccount(id, { targetAmount })
    set((state) => ({ accounts: state.accounts.map((a) => (a.id === id ? account : a)) }))
  },

  closeAccount: async (id) => {
    const accounts = await apiCloseAccount(id)
    if (get().activeAccountId === id) {
      setActiveAccountId(null)
      set({ activeAccountId: null })
    }
    set({ accounts })
    get().pushToast({ title: 'Compte clôturé', tone: 'info' })
  },

  moveBetweenAccounts: async ({ fromAccountId, toAccountId, amount }) => {
    const { ref, accounts } = await apiMoveBetweenAccounts({ fromAccountId, toAccountId, amount })
    set({ accounts })
    get().pushToast({ title: 'Virement effectué', description: `${amount.toLocaleString('fr-FR')} FCFA déplacés`, tone: 'success' })
    return { ref }
  },

  sendMoney: async ({ phone, name, amount, motif, pin }) => {
    const { ref, total, contact, user, transaction } = await apiTransfer({ phone, name, amount, motif, pin })
    set((state) => ({
      user,
      contacts: contact && !state.contacts.some((c) => c.id === contact.id) ? [contact, ...state.contacts] : state.contacts,
      transactions: [transaction, ...state.transactions],
    }))
    void get().refreshAccounts()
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
    void get().refreshAccounts()
    get().pushToast({ title: 'Recharge réussie', description: `+${amount.toLocaleString('fr-FR')} FCFA crédités`, tone: 'success' })
    return { ref }
  },

  withdraw: async ({ method, amount, pin }) => {
    const { ref, total, user, transaction } = await apiWithdraw({ method, amount, pin })
    set((state) => ({ user, transactions: [transaction, ...state.transactions] }))
    void get().refreshAccounts()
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
    void get().refreshAccounts()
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
    void get().refreshAccounts()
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
