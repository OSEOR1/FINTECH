import {
  LayoutGrid,
  Wallet,
  ArrowLeftRight,
  CreditCard,
  Receipt,
  Smartphone,
  Zap,
  ShieldCheck,
  Settings,
  type LucideIcon,
} from 'lucide-react'

export interface NavItem {
  to: string
  label: string
  icon: LucideIcon
  badgeKey?: 'invoices'
}

export interface NavSection {
  title?: string
  items: NavItem[]
}

export const navSections: NavSection[] = [
  {
    items: [
      { to: '/dashboard', label: 'Tableau de bord', icon: LayoutGrid },
      { to: '/portefeuille', label: 'Mon portefeuille', icon: Wallet },
      { to: '/transferts', label: 'Transferts', icon: ArrowLeftRight },
      { to: '/recharge', label: 'Recharge', icon: CreditCard },
      { to: '/paiements', label: 'Paiements', icon: Receipt, badgeKey: 'invoices' },
    ],
  },
  {
    title: 'Services',
    items: [
      { to: '/credit', label: 'Crédit & forfaits', icon: Smartphone },
      { to: '/factures', label: 'Factures', icon: Zap },
    ],
  },
  {
    title: 'Compte',
    items: [
      { to: '/kyc', label: 'KYC & sécurité', icon: ShieldCheck },
      { to: '/parametres', label: 'Paramètres', icon: Settings },
    ],
  },
]

export const mobileNavItems: NavItem[] = [
  { to: '/dashboard', label: 'Accueil', icon: LayoutGrid },
  { to: '/transferts', label: 'Transferts', icon: ArrowLeftRight },
  { to: '/paiements', label: 'Paiements', icon: Receipt },
  { to: '/parametres', label: 'Compte', icon: Settings },
]
