import type {
  Contact,
  CreditPlan,
  Invoice,
  KycLevel,
  Operator,
  QuickService,
  Transaction,
  UserProfile,
} from '../types'

export const initialUser: UserProfile = {
  name: 'Afi Koami',
  initials: 'AK',
  phone: '+228 90 12 34 56',
  email: 'afi.koami@easyexchange.tg',
  accountNumber: 'EX-2026-004471',
  levelLabel: 'Niveau intermédiaire',
  balance: 245800,
  verified: true,
  pinEnabled: true,
  twoFaEnabled: true,
  notificationsEnabled: true,
  language: 'Français',
}

export const initialContacts: Contact[] = [
  { id: 'c1', name: 'Koffi Mensah', phone: '+228 90 12 34 56', accountRef: 'EX-2026-001182', initials: 'KM' },
  { id: 'c2', name: 'Ama Sena', phone: '+228 91 22 45 09', accountRef: 'EX-2026-003390', initials: 'AS' },
  { id: 'c3', name: 'Edem Atsu', phone: '+228 92 87 61 14', accountRef: 'EX-2026-002207', initials: 'EA' },
  { id: 'c4', name: 'Yawa Agbeko', phone: '+228 93 45 78 20', accountRef: 'EX-2026-004552', initials: 'YA' },
]

export const initialTransactions: Transaction[] = [
  {
    id: 't1',
    kind: 'recharge',
    label: 'Recharge T-Money',
    meta: "Aujourd'hui, 10h14",
    amount: 50000,
    status: 'Validé',
    ref: 'TMN-20260609-40021',
    timestamp: Date.now() - 1000 * 60 * 60 * 3,
  },
  {
    id: 't2',
    kind: 'transfer_out',
    label: 'Transfert vers Koffi M.',
    meta: 'Hier, 17h30',
    amount: -15000,
    status: 'Validé',
    ref: 'TRF-20260608-83210',
    timestamp: Date.now() - 1000 * 60 * 60 * 20,
  },
  {
    id: 't3',
    kind: 'bill',
    label: 'Facture CEET',
    meta: '08 juin, 09h00',
    amount: -12500,
    status: 'Payé',
    ref: 'CEET-20260608-88274',
    timestamp: Date.now() - 1000 * 60 * 60 * 30,
  },
  {
    id: 't4',
    kind: 'recharge',
    label: 'Recharge Wave',
    meta: '07 juin, 14h22',
    amount: 100000,
    status: 'Validé',
    ref: 'WAV-20260607-10093',
    timestamp: Date.now() - 1000 * 60 * 60 * 48,
  },
  {
    id: 't5',
    kind: 'transfer_in',
    label: 'Reçu de Ama Sena',
    meta: '05 juin, 11h05',
    amount: 30000,
    status: 'Validé',
    ref: 'TRF-20260605-33812',
    timestamp: Date.now() - 1000 * 60 * 60 * 96,
  },
  {
    id: 't6',
    kind: 'withdrawal',
    label: 'Retrait vers Mobile Money',
    meta: '03 juin, 08h40',
    amount: -20000,
    status: 'Validé',
    ref: 'WDR-20260603-77120',
    timestamp: Date.now() - 1000 * 60 * 60 * 144,
  },
]

export const quickServices: QuickService[] = [
  { id: 'flooz', name: 'Flooz Moov', code: 'FLOOZ', color: 'bg-amber-100', textColor: 'text-amber-700' },
  { id: 'tmoney', name: 'T-Money', code: 'T-MNY', color: 'bg-sky-100', textColor: 'text-sky-700' },
  { id: 'wave', name: 'Wave', code: 'WAVE', color: 'bg-emerald-100', textColor: 'text-emerald-700' },
  { id: 'ceet', name: 'CEET', code: 'CEET', color: 'bg-rose-100', textColor: 'text-rose-700' },
]

export const initialInvoices: Invoice[] = [
  {
    id: 'inv1',
    provider: 'CEET',
    category: 'Électricité',
    label: 'Facture CEET — Juin 2026',
    amount: 12500,
    dueDate: '15 juin 2026',
    status: 'due',
    ref: 'CEET-88301',
    color: 'bg-rose-100 text-rose-700',
  },
  {
    id: 'inv2',
    provider: 'YAS',
    category: 'Eau',
    label: 'Facture YAS — Juin 2026',
    amount: 6200,
    dueDate: '18 juin 2026',
    status: 'due',
    ref: 'YAS-40217',
    color: 'bg-cyan-100 text-cyan-700',
  },
  {
    id: 'inv3',
    provider: 'Togocom',
    category: 'Internet',
    label: 'Abonnement Internet Togocom',
    amount: 15000,
    dueDate: '20 juin 2026',
    status: 'due',
    ref: 'TGC-90114',
    color: 'bg-indigo-100 text-indigo-700',
  },
  {
    id: 'inv4',
    provider: 'CEET',
    category: 'Électricité',
    label: 'Facture CEET — Mai 2026',
    amount: 11800,
    dueDate: '15 mai 2026',
    status: 'paid',
    ref: 'CEET-88274',
    color: 'bg-rose-100 text-rose-700',
  },
]

export const operators: Operator[] = [
  {
    id: 'togocel',
    name: 'Togocel — Crédit & forfaits',
    color: 'bg-indigo-100',
    textColor: 'text-indigo-700',
    plans: [
      { id: 'tg-credit-1000', label: 'Crédit de communication', price: 1000, detail: 'Crédit direct' },
      { id: 'tg-credit-2000', label: 'Crédit de communication', price: 2000, detail: 'Crédit direct' },
      { id: 'tg-data-5go', label: 'Forfait Internet 5 Go', price: 3000, detail: 'Valable 30 jours' },
      { id: 'tg-data-10go', label: 'Forfait Internet 10 Go', price: 5000, detail: 'Valable 30 jours' },
    ],
  },
  {
    id: 'moov',
    name: 'Moov Togo — Crédit & forfaits',
    color: 'bg-amber-100',
    textColor: 'text-amber-700',
    plans: [
      { id: 'mv-credit-1000', label: 'Crédit de communication', price: 1000, detail: 'Crédit direct' },
      { id: 'mv-credit-2000', label: 'Crédit de communication', price: 2000, detail: 'Crédit direct' },
      { id: 'mv-data-5go', label: 'Forfait Internet 5 Go', price: 2800, detail: 'Valable 30 jours' },
      { id: 'mv-data-10go', label: 'Forfait Internet 10 Go', price: 4800, detail: 'Valable 30 jours' },
    ],
  },
]

export const kycLevels: KycLevel[] = [
  {
    level: 1,
    title: 'Niveau 1 — Basique',
    detail: 'Numéro de téléphone · Dépôt 50 000 / jour',
    status: 'verified',
  },
  {
    level: 2,
    title: 'Niveau 2 — Intermédiaire',
    detail: 'CNI / Passeport · Dépôt 500 000 / jour',
    status: 'active',
  },
  {
    level: 3,
    title: 'Niveau 3 — Avancé',
    detail: 'Justificatif domicile · Plafonds illimités',
    status: 'incomplete',
  },
]

export const transferFee = 250
export const dailyTransferLimit = 200000

export function findPlan(operatorId: string, planId: string): CreditPlan | undefined {
  return operators.find((o) => o.id === operatorId)?.plans.find((p) => p.id === planId)
}
