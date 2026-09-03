import { useState, type ReactNode } from 'react'
import { CheckCircle2, Copy, Check } from 'lucide-react'
import MobileMoneyPicker from './MobileMoneyPicker'
import { PAYMENT_CATEGORY_META, cryptoCurrencies, type PaymentCategory } from '../../data/paymentMethods'
import type { MobileMoneyOperator } from '../../data/mobileMoneyOperators'
import type { PaymentMethodState } from '../../hooks/usePaymentMethod'
import { useT } from '../../i18n/I18nContext'

interface PaymentMethodFieldsProps {
  state: PaymentMethodState
  categories: PaymentCategory[]
  operators: MobileMoneyOperator[]
  /** Rendered in place of the field section when `state.category` is
   * 'wallet' — that method has no fields of its own, so the caller decides
   * what to show there (typically a balance summary). */
  walletSlot?: ReactNode
}

/** The category-tile grid + whichever fields that category needs (operator
 * search, PayPal email, crypto deposit address) — shared by every screen
 * that lets someone pay/recharge with a direct method. */
export default function PaymentMethodFields({ state, categories, operators, walletSlot }: PaymentMethodFieldsProps) {
  const t = useT()
  const [addressCopied, setAddressCopied] = useState(false)

  async function copyCryptoAddress() {
    try {
      await navigator.clipboard.writeText(state.crypto.address)
      setAddressCopied(true)
      setTimeout(() => setAddressCopied(false), 2000)
    } catch {
      // clipboard API unavailable — the address stays visible for a manual copy
    }
  }

  return (
    <div>
      <p className="mb-3 text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Méthode')}</p>
      <div className="mb-6 grid grid-cols-2 gap-3">
        {categories.map((id) => {
          const c = PAYMENT_CATEGORY_META[id]
          return (
            <button
              key={c.id}
              type="button"
              onClick={() => state.setCategory(c.id)}
              className={`flex items-start gap-3 rounded-xl border p-3.5 text-left transition-colors ${
                state.category === c.id ? 'border-brand-400 bg-brand-50/60' : 'border-slate-200 hover:bg-slate-50'
              }`}
            >
              <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-white text-brand-600 shadow-sm">
                <c.icon className="h-[18px] w-[18px]" />
              </div>
              <div className="min-w-0">
                <p className="text-sm font-medium text-slate-800">{t(c.label)}</p>
                <p className="truncate text-[11px] text-slate-400">{t(c.desc)}</p>
              </div>
              {state.category === c.id && <CheckCircle2 className="ml-auto h-4 w-4 shrink-0 text-brand-600" />}
            </button>
          )
        })}
      </div>

      {state.category === 'wallet' && walletSlot}

      {state.category === 'mobile_money' && (
        <div className="mb-6 rounded-xl bg-slate-50 p-4">
          <MobileMoneyPicker
            operators={operators}
            operator={state.operator}
            onSelectOperator={state.selectOperator}
            phone={state.phone}
            onPhoneChange={state.onPhoneChange}
            phoneConfirmed={state.phoneConfirmed}
            onConfirmPhone={state.confirmPhone}
          />
        </div>
      )}

      {state.category === 'paypal' && (
        <div className="mb-6 space-y-1.5 rounded-xl bg-slate-50 p-4">
          <p className="text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Email du compte PayPal')}</p>
          <input
            type="email"
            value={state.paypalEmail}
            onChange={(e) => {
              state.setPaypalEmail(e.target.value)
              state.setMethodError('')
            }}
            placeholder="vous@exemple.com"
            className="w-full rounded-xl border border-slate-200 bg-white px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
          />
        </div>
      )}

      {state.category === 'crypto' && (
        <div className="mb-6 space-y-3 rounded-xl bg-slate-50 p-4">
          <p className="text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Actif')}</p>
          <div className="grid grid-cols-4 gap-2">
            {cryptoCurrencies.map((c) => (
              <button
                type="button"
                key={c.id}
                onClick={() => state.setCrypto(c)}
                className={`flex flex-col items-center gap-1 rounded-xl border p-2.5 transition-colors ${
                  state.crypto.id === c.id ? 'border-brand-400 bg-white' : 'border-transparent bg-white/60 hover:bg-white'
                }`}
              >
                <span className={`flex h-8 w-8 items-center justify-center rounded-full text-sm font-bold ${c.color} ${c.textColor}`}>
                  {c.symbol}
                </span>
                <span className="text-[11px] font-semibold text-slate-600">{c.id}</span>
              </button>
            ))}
          </div>

          <div>
            <p className="mb-1.5 text-xs font-semibold uppercase tracking-wide text-slate-500">
              {t('Adresse de dépôt')} {state.crypto.label}
            </p>
            <div className="flex items-center gap-2 rounded-xl border border-slate-200 bg-white px-3.5 py-2.5">
              <code className="flex-1 overflow-x-auto whitespace-nowrap font-mono text-xs text-slate-700">{state.crypto.address}</code>
              <button
                type="button"
                onClick={copyCryptoAddress}
                className="flex shrink-0 items-center gap-1 rounded-lg bg-slate-100 px-2.5 py-1.5 text-xs font-semibold text-slate-600 hover:text-brand-700"
              >
                {addressCopied ? <Check className="h-3.5 w-3.5 text-emerald-600" /> : <Copy className="h-3.5 w-3.5" />}
                {addressCopied ? t('Copié') : t('Copier')}
              </button>
            </div>
            <p className="mt-1.5 text-[11px] text-slate-400">
              {t('Envoyez le montant équivalent depuis votre portefeuille, puis confirmez ci-dessous.')}
            </p>
          </div>
        </div>
      )}
    </div>
  )
}
