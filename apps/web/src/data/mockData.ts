import type { QuickService } from '../types'

// Quick-access shortcuts on the dashboard (Flooz/T-Money/Wave/CEET tiles).
// These are just navigation shortcuts to /recharge and /factures — there's
// no backend catalog for them, unlike operators/invoices/kyc levels which
// are now fetched live from the API (see src/api/walletApi.ts).
export const quickServices: QuickService[] = [
  { id: 'flooz', name: 'Flooz Moov', code: 'FLOOZ', color: 'bg-amber-100', textColor: 'text-amber-700' },
  { id: 'tmoney', name: 'T-Money', code: 'T-MNY', color: 'bg-sky-100', textColor: 'text-sky-700' },
  { id: 'wave', name: 'Wave', code: 'WAVE', color: 'bg-emerald-100', textColor: 'text-emerald-700' },
  { id: 'ceet', name: 'CEET', code: 'CEET', color: 'bg-rose-100', textColor: 'text-rose-700' },
]

// Mirrors WalletService's hardcoded fee constants on the backend — used for
// client-side copy/pre-validation before the real check happens server-side.
export const transferFee = 250
export const dailyTransferLimit = 200000
