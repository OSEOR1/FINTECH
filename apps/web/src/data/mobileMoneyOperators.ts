export type Region = 'west' | 'east' | 'central' | 'south' | 'north'

export interface MobileMoneyOperator {
  id: string
  name: string
  country: string
  flag: string
  dialCode: string
  region: Region
  color: string
  textColor: string
}

const BRAND_STYLE: Record<string, { color: string; textColor: string }> = {
  'Flooz (Moov)': { color: 'bg-amber-100', textColor: 'text-amber-700' },
  'T-Money': { color: 'bg-sky-100', textColor: 'text-sky-700' },
  'Orange Money': { color: 'bg-orange-100', textColor: 'text-orange-700' },
  'MTN MoMo': { color: 'bg-yellow-100', textColor: 'text-yellow-700' },
  'Moov Money': { color: 'bg-blue-100', textColor: 'text-blue-700' },
  Wave: { color: 'bg-cyan-100', textColor: 'text-cyan-700' },
  'Free Money': { color: 'bg-fuchsia-100', textColor: 'text-fuchsia-700' },
  'AirtelTigo Money': { color: 'bg-rose-100', textColor: 'text-rose-700' },
  'Airtel Money': { color: 'bg-red-100', textColor: 'text-red-700' },
  'Vodafone Cash': { color: 'bg-red-100', textColor: 'text-red-700' },
  OPay: { color: 'bg-teal-100', textColor: 'text-teal-700' },
  PalmPay: { color: 'bg-violet-100', textColor: 'text-violet-700' },
  'M-Pesa': { color: 'bg-lime-100', textColor: 'text-lime-700' },
  EcoCash: { color: 'bg-emerald-100', textColor: 'text-emerald-700' },
  'Africell Money': { color: 'bg-purple-100', textColor: 'text-purple-700' },
}

function op(name: string, country: string, flag: string, dialCode: string, region: Region): MobileMoneyOperator {
  const style = BRAND_STYLE[name] ?? { color: 'bg-slate-100', textColor: 'text-slate-700' }
  return { id: `${country}-${name}`, name, country, flag, dialCode, region, ...style }
}

/** A broad (not exhaustive) list of the mobile money services actually used
 * across Africa — the goal is that whichever country/operator someone is
 * on, they find it here instead of only Togo's three. Real telecom APIs
 * aren't available to us, so choosing one plus a phone number drives the
 * same internal-ledger recharge/transfer as every other method. */
export const mobileMoneyOperators: MobileMoneyOperator[] = [
  op('Flooz (Moov)', 'Togo', '🇹🇬', '+228', 'west'),
  op('T-Money', 'Togo', '🇹🇬', '+228', 'west'),
  op('Orange Money', "Côte d'Ivoire", '🇨🇮', '+225', 'west'),
  op('MTN MoMo', "Côte d'Ivoire", '🇨🇮', '+225', 'west'),
  op('Moov Money', "Côte d'Ivoire", '🇨🇮', '+225', 'west'),
  op('Wave', "Côte d'Ivoire", '🇨🇮', '+225', 'west'),
  op('Orange Money', 'Sénégal', '🇸🇳', '+221', 'west'),
  op('Wave', 'Sénégal', '🇸🇳', '+221', 'west'),
  op('Free Money', 'Sénégal', '🇸🇳', '+221', 'west'),
  op('MTN MoMo', 'Ghana', '🇬🇭', '+233', 'west'),
  op('AirtelTigo Money', 'Ghana', '🇬🇭', '+233', 'west'),
  op('Vodafone Cash', 'Ghana', '🇬🇭', '+233', 'west'),
  op('OPay', 'Nigeria', '🇳🇬', '+234', 'west'),
  op('PalmPay', 'Nigeria', '🇳🇬', '+234', 'west'),
  op('MTN MoMo', 'Nigeria', '🇳🇬', '+234', 'west'),
  op('Orange Money', 'Burkina Faso', '🇧🇫', '+226', 'west'),
  op('Moov Money', 'Burkina Faso', '🇧🇫', '+226', 'west'),
  op('Orange Money', 'Mali', '🇲🇱', '+223', 'west'),
  op('Moov Money', 'Mali', '🇲🇱', '+223', 'west'),
  op('MTN MoMo', 'Bénin', '🇧🇯', '+229', 'west'),
  op('Moov Money', 'Bénin', '🇧🇯', '+229', 'west'),
  op('Orange Money', 'Niger', '🇳🇪', '+227', 'west'),
  op('Moov Money', 'Niger', '🇳🇪', '+227', 'west'),
  op('Orange Money', 'Guinée', '🇬🇳', '+224', 'west'),
  op('MTN MoMo', 'Guinée', '🇬🇳', '+224', 'west'),
  op('Orange Money', 'Sierra Leone', '🇸🇱', '+232', 'west'),
  op('Africell Money', 'Sierra Leone', '🇸🇱', '+232', 'west'),
  op('M-Pesa', 'Kenya', '🇰🇪', '+254', 'east'),
  op('Airtel Money', 'Kenya', '🇰🇪', '+254', 'east'),
  op('M-Pesa', 'Tanzanie', '🇹🇿', '+255', 'east'),
  op('MTN MoMo', 'Ouganda', '🇺🇬', '+256', 'east'),
  op('Airtel Money', 'Ouganda', '🇺🇬', '+256', 'east'),
  op('MTN MoMo', 'Rwanda', '🇷🇼', '+250', 'east'),
  op('MTN MoMo', 'Cameroun', '🇨🇲', '+237', 'central'),
  op('Orange Money', 'Cameroun', '🇨🇲', '+237', 'central'),
  op('EcoCash', 'Zimbabwe', '🇿🇼', '+263', 'south'),
  op('Orange Money', 'Maroc', '🇲🇦', '+212', 'north'),
]

export const westAfricaOperators = mobileMoneyOperators.filter((o) => o.region === 'west')
