import { useState } from 'react'
import type { MobileMoneyOperator } from '../data/mobileMoneyOperators'
import { cryptoCurrencies, type PaymentCategory } from '../data/paymentMethods'

/** Shared state + logic behind every "pay/recharge with a direct method"
 * screen (Recharge, and now paying an invoice) — picking mobile money,
 * card, PayPal or crypto works identically everywhere; only what happens
 * once the method is confirmed differs per caller. */
export function usePaymentMethod(initial: { category?: PaymentCategory; operator?: MobileMoneyOperator | null } = {}) {
  const [category, setCategoryState] = useState<PaymentCategory>(initial.category ?? 'mobile_money')
  const [operator, setOperator] = useState<MobileMoneyOperator | null>(initial.operator ?? null)
  const [phone, setPhone] = useState(initial.operator ? initial.operator.dialCode + ' ' : '')
  const [phoneConfirmed, setPhoneConfirmed] = useState(false)
  const [paypalEmail, setPaypalEmail] = useState('')
  const [crypto, setCrypto] = useState(cryptoCurrencies[0])
  const [methodError, setMethodError] = useState('')

  function setCategory(next: PaymentCategory) {
    setCategoryState(next)
    setMethodError('')
  }

  function selectOperator(o: MobileMoneyOperator) {
    setOperator(o)
    setPhone(o.dialCode + ' ')
    setPhoneConfirmed(false)
  }

  function onPhoneChange(v: string) {
    setPhone(v)
    setPhoneConfirmed(false)
    setMethodError('')
  }

  function confirmPhone() {
    const digits = phone.replace(/\D/g, '')
    if (digits.length < 8) {
      setMethodError('Entrez un numéro de téléphone valide.')
      return
    }
    setMethodError('')
    setPhoneConfirmed(true)
  }

  // Composes the label shown throughout the confirmation modal, receipt and
  // transaction history — the only place each method's specifics (operator,
  // phone, email, crypto asset) surface, since the backend just stores it
  // as free text. "Solde easyExchange" matches the backend's own sentinel
  // for "debit the wallet balance", so wallet-mode callers can send it as-is.
  function methodLabel(): string {
    if (category === 'wallet') return 'Solde easyExchange'
    if (category === 'mobile_money' && operator) return `${operator.name} (${phone.trim()})`
    if (category === 'card') return 'Carte bancaire'
    if (category === 'paypal') return `PayPal (${paypalEmail.trim()})`
    if (category === 'crypto') return `Crypto — ${crypto.label}`
    return ''
  }

  /** Validates only the method-specific fields (not amount/balance, which
   * differ per caller) — returns whether the method is ready to submit. */
  function validateMethod(): boolean {
    if (category === 'mobile_money') {
      if (!operator) {
        setMethodError('Choisissez votre opérateur mobile money.')
        return false
      }
      if (!phoneConfirmed) {
        setMethodError('Confirmez votre numéro de téléphone avant de continuer.')
        return false
      }
    }
    if (category === 'paypal' && !/^\S+@\S+\.\S+$/.test(paypalEmail.trim())) {
      setMethodError('Entrez une adresse email PayPal valide.')
      return false
    }
    setMethodError('')
    return true
  }

  return {
    category,
    setCategory,
    operator,
    selectOperator,
    phone,
    onPhoneChange,
    phoneConfirmed,
    confirmPhone,
    paypalEmail,
    setPaypalEmail,
    crypto,
    setCrypto,
    methodError,
    setMethodError,
    methodLabel,
    validateMethod,
  }
}

export type PaymentMethodState = ReturnType<typeof usePaymentMethod>
