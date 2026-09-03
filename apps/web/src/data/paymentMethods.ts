import { Wallet2, Smartphone, CreditCard, Wallet, Bitcoin, type LucideIcon } from 'lucide-react'

/** Every direct payment method available across the app. "wallet" (paying
 * from the easyExchange balance itself) only makes sense where there's a
 * balance to draw from — invoices — so pages that don't need it (Recharge)
 * simply never include it in the tile list they render. */
export type PaymentCategory = 'wallet' | 'mobile_money' | 'card' | 'paypal' | 'crypto'

export interface PaymentCategoryMeta {
  id: PaymentCategory
  label: string
  desc: string
  icon: LucideIcon
}

export const PAYMENT_CATEGORY_META: Record<PaymentCategory, PaymentCategoryMeta> = {
  wallet: { id: 'wallet', label: 'Solde easyExchange', desc: 'Utiliser votre solde', icon: Wallet2 },
  mobile_money: { id: 'mobile_money', label: 'Mobile Money', desc: 'Flooz, Orange Money, M-Pesa...', icon: Smartphone },
  card: { id: 'card', label: 'Carte bancaire', desc: 'Visa, Mastercard', icon: CreditCard },
  paypal: { id: 'paypal', label: 'PayPal', desc: 'Compte PayPal', icon: Wallet },
  crypto: { id: 'crypto', label: 'Crypto', desc: 'BTC, ETH, USDT, USDC', icon: Bitcoin },
}

export interface CryptoCurrency {
  id: string
  label: string
  symbol: string
  address: string
  color: string
  textColor: string
}

export const cryptoCurrencies: CryptoCurrency[] = [
  { id: 'BTC', label: 'Bitcoin', symbol: '₿', address: 'bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh', color: 'bg-orange-100', textColor: 'text-orange-700' },
  { id: 'ETH', label: 'Ethereum', symbol: 'Ξ', address: '0x71C7656EC7ab88b098defB751B7401B5f6d8976', color: 'bg-indigo-100', textColor: 'text-indigo-700' },
  { id: 'USDT', label: 'USDT (Tether)', symbol: '₮', address: 'TXYZbQ2JZ8k3d4hR9vN1sMcW7pL5eK6tGh4a2', color: 'bg-emerald-100', textColor: 'text-emerald-700' },
  { id: 'USDC', label: 'USD Coin', symbol: '$', address: '0x4B0d8B3aA0f6c9e2B7a1D5f83C6e1b9A0c1f2A9', color: 'bg-sky-100', textColor: 'text-sky-700' },
]
