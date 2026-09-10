import {
  LayoutGrid,
  Wallet,
  Layers,
  ArrowLeftRight,
  CreditCard,
  Receipt,
  Smartphone,
  Zap,
  ShieldCheck,
  Settings,
  Users,
  KeyRound,
  type LucideIcon,
} from 'lucide-react'
import type { AccountType } from '../types'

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

const coreItems: NavItem[] = [
  { to: '/dashboard', label: 'Tableau de bord', icon: LayoutGrid },
  { to: '/portefeuille', label: 'Mon portefeuille', icon: Wallet },
  { to: '/comptes', label: 'Comptes & caisses', icon: Layers },
  { to: '/transferts', label: 'Transferts', icon: ArrowLeftRight },
  { to: '/recharge', label: 'Recharge', icon: CreditCard },
  { to: '/paiements', label: 'Paiements', icon: Receipt, badgeKey: 'invoices' },
]

const accountItems: NavItem[] = [
  { to: '/kyc', label: 'KYC & sécurité', icon: ShieldCheck },
  { to: '/parametres', label: 'Paramètres', icon: Settings },
]

/** Personal accounts get consumer telecom services; business accounts trade
 * those for team management and API integration, matching what a company
 * actually needs (see the landing page's "Entreprise" pitch). */
export function getNavSections(accountType: AccountType): NavSection[] {
  if (accountType === 'business') {
    return [
      { items: coreItems },
      {
        title: 'Entreprise',
        items: [
          { to: '/factures', label: 'Factures', icon: Zap },
          { to: '/equipe', label: 'Équipe', icon: Users },
          { to: '/cles-api', label: 'Clés API', icon: KeyRound },
        ],
      },
      { title: 'Compte', items: accountItems },
    ]
  }

  return [
    { items: coreItems },
    {
      title: 'Services',
      items: [
        { to: '/credit', label: 'Crédit & forfaits', icon: Smartphone },
        { to: '/factures', label: 'Factures', icon: Zap },
      ],
    },
    { title: 'Compte', items: accountItems },
  ]
}

export const mobileNavItems: NavItem[] = [
  { to: '/dashboard', label: 'Accueil', icon: LayoutGrid },
  { to: '/transferts', label: 'Transferts', icon: ArrowLeftRight },
  { to: '/paiements', label: 'Paiements', icon: Receipt },
  { to: '/parametres', label: 'Compte', icon: Settings },
]
