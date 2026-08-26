import { create } from 'zustand'
import {
  findPlan,
  initialContacts,
  initialInvoices,
  initialTransactions,
  initialUser,
  transferFee,
} from '../data/mockData'
import type { Contact, Invoice, Transaction, UserProfile } from '../types'
import { genRef } from '../lib/format'

interface ToastMessage {
  id: string
  title: string
  description?: string
  tone: 'success' | 'error' | 'info'
}

interface AppState {
  user: UserProfile
  contacts: Contact[]
  transactions: Transaction[]
  invoices: Invoice[]
  toasts: ToastMessage[]

  addTransaction: (tx: Omit<Transaction, 'id' | 'timestamp'>) => void
  sendMoney: (params: { contact: Contact; amount: number; motif?: string }) => { ref: string; total: number }
  recharge: (params: { method: string; amount: number }) => { ref: string }
  withdraw: (params: { method: string; amount: number }) => { ref: string; total: number }
  payInvoice: (invoiceId: string) => { ref: string } | undefined
  buyPlan: (operatorId: string, planId: string) => { ref: string } | undefined
  toggleSecurity: (key: 'pinEnabled' | 'twoFaEnabled' | 'notificationsEnabled') => void
  updateProfile: (partial: Partial<Pick<UserProfile, 'name' | 'email' | 'phone' | 'language'>>) => void
  hydrateIdentity: (identity: Pick<UserProfile, 'name' | 'initials' | 'email' | 'phone'>) => void
  addContact: (contact: Omit<Contact, 'id' | 'initials'>) => Contact
  pushToast: (toast: Omit<ToastMessage, 'id'>) => void
  dismissToast: (id: string) => void
}

const withdrawFee = 100

export const useAppStore = create<AppState>((set, get) => ({
  user: initialUser,
  contacts: initialContacts,
  transactions: initialTransactions,
  invoices: initialInvoices,
  toasts: [],

  addTransaction: (tx) => {
    const newTx: Transaction = { ...tx, id: crypto.randomUUID(), timestamp: Date.now() }
    set((state) => ({ transactions: [newTx, ...state.transactions] }))
  },

  sendMoney: ({ contact, amount, motif }) => {
    const total = amount + transferFee
    const ref = genRef('TRF')
    set((state) => ({
      user: { ...state.user, balance: state.user.balance - total },
      transactions: [
        {
          id: crypto.randomUUID(),
          kind: 'transfer_out',
          label: `Transfert vers ${contact.name}`,
          meta: motif ? motif : "À l'instant",
          amount: -amount,
          status: 'Validé',
          ref,
          timestamp: Date.now(),
        },
        ...state.transactions,
      ],
    }))
    get().pushToast({
      title: 'Transfert effectué',
      description: `${contact.name} a été notifié instantanément`,
      tone: 'success',
    })
    return { ref, total }
  },

  recharge: ({ method, amount }) => {
    const ref = genRef(method.slice(0, 3).toUpperCase())
    set((state) => ({
      user: { ...state.user, balance: state.user.balance + amount },
      transactions: [
        {
          id: crypto.randomUUID(),
          kind: 'recharge',
          label: `Recharge ${method}`,
          meta: "À l'instant",
          amount,
          status: 'Validé',
          ref,
          timestamp: Date.now(),
        },
        ...state.transactions,
      ],
    }))
    get().pushToast({ title: 'Recharge réussie', description: `+${amount.toLocaleString('fr-FR')} FCFA crédités`, tone: 'success' })
    return { ref }
  },

  withdraw: ({ method, amount }) => {
    const total = amount + withdrawFee
    const ref = genRef('WDR')
    set((state) => ({
      user: { ...state.user, balance: state.user.balance - total },
      transactions: [
        {
          id: crypto.randomUUID(),
          kind: 'withdrawal',
          label: `Retrait vers ${method}`,
          meta: "À l'instant",
          amount: -amount,
          status: 'Validé',
          ref,
          timestamp: Date.now(),
        },
        ...state.transactions,
      ],
    }))
    get().pushToast({ title: 'Retrait effectué', description: `${amount.toLocaleString('fr-FR')} FCFA envoyés vers ${method}`, tone: 'success' })
    return { ref, total }
  },

  payInvoice: (invoiceId) => {
    const invoice = get().invoices.find((i) => i.id === invoiceId)
    if (!invoice || invoice.status === 'paid') return undefined
    const ref = genRef(invoice.provider.slice(0, 4).toUpperCase())
    set((state) => ({
      user: { ...state.user, balance: state.user.balance - invoice.amount },
      invoices: state.invoices.map((i) => (i.id === invoiceId ? { ...i, status: 'paid' } : i)),
      transactions: [
        {
          id: crypto.randomUUID(),
          kind: 'bill',
          label: invoice.label,
          meta: "À l'instant",
          amount: -invoice.amount,
          status: 'Payé',
          ref,
          timestamp: Date.now(),
        },
        ...state.transactions,
      ],
    }))
    get().pushToast({ title: 'Facture payée', description: invoice.label, tone: 'success' })
    return { ref }
  },

  buyPlan: (operatorId, planId) => {
    const plan = findPlan(operatorId, planId)
    if (!plan) return undefined
    const ref = genRef('CRD')
    set((state) => ({
      user: { ...state.user, balance: state.user.balance - plan.price },
      transactions: [
        {
          id: crypto.randomUUID(),
          kind: 'credit',
          label: plan.label,
          meta: "À l'instant",
          amount: -plan.price,
          status: 'Validé',
          ref,
          timestamp: Date.now(),
        },
        ...state.transactions,
      ],
    }))
    get().pushToast({ title: 'Achat effectué', description: plan.label, tone: 'success' })
    return { ref }
  },

  toggleSecurity: (key) => {
    set((state) => ({ user: { ...state.user, [key]: !state.user[key] } }))
  },

  updateProfile: (partial) => {
    set((state) => ({ user: { ...state.user, ...partial } }))
    get().pushToast({ title: 'Profil mis à jour', tone: 'success' })
  },

  hydrateIdentity: (identity) => {
    set((state) => ({ user: { ...state.user, ...identity } }))
  },

  addContact: (contact) => {
    const initials = contact.name
      .split(' ')
      .map((p) => p[0])
      .slice(0, 2)
      .join('')
      .toUpperCase()
    const newContact: Contact = { ...contact, id: crypto.randomUUID(), initials }
    set((state) => ({ contacts: [newContact, ...state.contacts] }))
    return newContact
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
