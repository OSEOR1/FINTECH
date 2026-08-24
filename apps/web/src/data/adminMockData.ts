import type {
  AdminTransaction,
  AdminUser,
  ApiPartner,
  DailyVolumePoint,
  KycSubmission,
  SystemSettings,
} from '../adminTypes'

export const initialAdminUsers: AdminUser[] = [
  { id: 'u1', name: 'Afi Koami', initials: 'AK', phone: '+228 90 12 34 56', email: 'afi.koami@easyexchange.tg', joinDate: '12 janv. 2026', kycLevel: 2, status: 'active', balance: 245800 },
  { id: 'u2', name: 'Koffi Mensah', initials: 'KM', phone: '+228 90 12 34 56', email: 'koffi.mensah@easyexchange.tg', joinDate: '03 févr. 2026', kycLevel: 2, status: 'active', balance: 89200 },
  { id: 'u3', name: 'Edem Atsu', initials: 'EA', phone: '+228 92 87 61 14', email: 'edem.atsu@easyexchange.tg', joinDate: '19 févr. 2026', kycLevel: 1, status: 'suspended', balance: 512000 },
  { id: 'u4', name: 'Ama Sena', initials: 'AS', phone: '+228 91 22 45 09', email: 'ama.sena@easyexchange.tg', joinDate: '02 mars 2026', kycLevel: 3, status: 'active', balance: 1204500 },
  { id: 'u5', name: 'Yawa Agbeko', initials: 'YA', phone: '+228 93 45 78 20', email: 'yawa.agbeko@easyexchange.tg', joinDate: '28 mars 2026', kycLevel: 1, status: 'active', balance: 15300 },
  { id: 'u6', name: 'Komi Sogbadji', initials: 'KS', phone: '+228 96 33 12 88', email: 'komi.sogbadji@easyexchange.tg', joinDate: '14 avr. 2026', kycLevel: 2, status: 'active', balance: 67400 },
]

export const initialAdminTransactions: AdminTransaction[] = [
  { id: 'a1', kind: 'recharge', label: 'Recharge Wave — Afi K.', meta: '09/06 · 10h14 · +228 90 •• 12', amount: 100000, status: 'Validé', ref: 'WAV-20260609-10093', timestamp: Date.now() - 1000 * 60 * 30 },
  { id: 'a2', kind: 'withdrawal', label: 'Retrait suspect — Edem A.', meta: '09/06 · 09h52 · 500 000 FCFA', amount: -500000, status: 'Suspect', ref: 'WDR-20260609-77120', timestamp: Date.now() - 1000 * 60 * 55 },
  { id: 'a3', kind: 'transfer', label: 'Transfert P2P — Komi S. vers Mensah K.', meta: '09/06 · 09h30', amount: 25000, status: 'En cours', ref: 'TRF-20260609-83210', timestamp: Date.now() - 1000 * 60 * 70 },
  { id: 'a4', kind: 'bill', label: 'Facture CEET — Akosua M.', meta: '08/06 · 14h00 · Réf. 88274', amount: 12500, status: 'Payé', ref: 'CEET-20260608-88274', timestamp: Date.now() - 1000 * 60 * 60 * 20 },
  { id: 'a5', kind: 'withdrawal', label: 'Retrait — Yawa A.', meta: '08/06 · 11h20 · 40 000 FCFA', amount: -40000, status: 'Validé', ref: 'WDR-20260608-55310', timestamp: Date.now() - 1000 * 60 * 60 * 24 },
  { id: 'a6', kind: 'transfer', label: 'Transfert suspect — Komi S.', meta: '08/06 · 08h05 · 300 000 FCFA', amount: -300000, status: 'Suspect', ref: 'TRF-20260608-90211', timestamp: Date.now() - 1000 * 60 * 60 * 28 },
  { id: 'a7', kind: 'recharge', label: 'Recharge T-Money — Koffi M.', meta: '07/06 · 16h40', amount: 50000, status: 'Validé', ref: 'TMN-20260607-40021', timestamp: Date.now() - 1000 * 60 * 60 * 40 },
]

export const initialKycQueue: KycSubmission[] = [
  { id: 'k1', name: 'Yawa Agbeko', initials: 'YA', submittedDate: 'Soumis le 09/06', docType: 'CNI scannée', status: 'pending' },
  { id: 'k2', name: 'Koffi Fiagbenu', initials: 'KF', submittedDate: 'Soumis le 08/06', docType: 'Passeport', status: 'pending' },
  { id: 'k3', name: 'Mawuli Adzovi', initials: 'MA', submittedDate: 'Soumis le 08/06', docType: 'CNI scannée', status: 'pending' },
  { id: 'k4', name: 'Adjo Etsri', initials: 'AE', submittedDate: 'Soumis le 07/06', docType: 'Justif. domicile', status: 'pending' },
  { id: 'k5', name: 'Sena Kpodo', initials: 'SK', submittedDate: 'Soumis le 06/06', docType: 'CNI scannée', status: 'pending' },
]

export const initialApiPartners: ApiPartner[] = [
  { id: 'p1', name: 'CEET — Billing API', keyMasked: 'ex_live_••••••••4f2a', webhookUrl: 'https://api.ceet.tg/webhooks/easyexchange', status: 'active', createdAt: '14 janv. 2026' },
  { id: 'p2', name: 'Togocel — USSD Gateway', keyMasked: 'ex_live_••••••••9b71', webhookUrl: 'https://gw.togocel.tg/hooks/inbound', status: 'active', createdAt: '02 févr. 2026' },
  { id: 'p3', name: 'Partenaire Test — Sandbox', keyMasked: 'ex_test_••••••••0c13', webhookUrl: 'https://sandbox.partner.dev/hook', status: 'revoked', createdAt: '20 mars 2026' },
]

export const initialDailyVolume: DailyVolumePoint[] = [
  { day: 1, amount: 5200000 },
  { day: 2, amount: 6800000 },
  { day: 3, amount: 4900000 },
  { day: 4, amount: 8100000 },
  { day: 5, amount: 7200000 },
  { day: 6, amount: 7600000 },
  { day: 7, amount: 6100000 },
  { day: 8, amount: 8600000 },
  { day: 9, amount: 8420000 },
  { day: 10, amount: 3000000 },
  { day: 11, amount: 3400000 },
  { day: 12, amount: 4100000 },
  { day: 13, amount: 3700000 },
  { day: 14, amount: 4600000 },
  { day: 15, amount: 3900000 },
]

export const initialSystemSettings: SystemSettings = {
  transferFee: 250,
  withdrawalFee: 100,
  dailyTransferLimit: 200000,
  level2DailyLimit: 500000,
  maintenanceMode: false,
}

export const adminProfile = {
  name: 'Super Admin',
  initials: 'SA',
  role: 'Administrateur',
}
