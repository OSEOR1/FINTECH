import {
  LayoutGrid,
  Users,
  ArrowLeftRight,
  ShieldAlert,
  CreditCard,
  Receipt,
  BarChart3,
  Plug,
  Settings,
  ScrollText,
  type LucideIcon,
} from 'lucide-react'

export interface AdminNavItem {
  to: string
  label: string
  icon: LucideIcon
  badgeKey?: 'transactions' | 'kyc'
}

export interface AdminNavSection {
  title?: string
  items: AdminNavItem[]
}

export const adminNavSections: AdminNavSection[] = [
  {
    items: [
      { to: '/admin', label: "Vue d'ensemble", icon: LayoutGrid },
      { to: '/admin/utilisateurs', label: 'Utilisateurs', icon: Users },
      { to: '/admin/transactions', label: 'Transactions', icon: ArrowLeftRight, badgeKey: 'transactions' },
      { to: '/admin/kyc', label: 'KYC en attente', icon: ShieldAlert, badgeKey: 'kyc' },
    ],
  },
  {
    title: 'Finance',
    items: [
      { to: '/admin/recharges', label: 'Recharges / Retraits', icon: CreditCard },
      { to: '/admin/factures', label: 'Paiements factures', icon: Receipt },
      { to: '/admin/rapports', label: 'Rapports & stats', icon: BarChart3 },
    ],
  },
  {
    title: 'Système',
    items: [
      { to: '/admin/partenaires', label: 'Partenaires API', icon: Plug },
      { to: '/admin/parametres', label: 'Paramètres', icon: Settings },
      { to: '/admin/audit', label: 'Audit trail', icon: ScrollText },
    ],
  },
]
