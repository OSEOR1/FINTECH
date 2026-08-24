import { useEffect, useMemo, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Bell, Search, X } from 'lucide-react'
import { useAppStore } from '../../store/useAppStore'
import { formatCFA, formatDateLong } from '../../lib/format'

interface TopbarProps {
  title: string
  subtitle?: string
}

const notifications = [
  { id: 'n1', text: 'Votre facture CEET arrive à échéance dans 3 jours.' },
  { id: 'n2', text: 'Transfert de 30 000 FCFA reçu de Ama Sena.' },
  { id: 'n3', text: 'Votre compte a atteint le niveau intermédiaire.' },
]

export default function Topbar({ title, subtitle }: TopbarProps) {
  const navigate = useNavigate()
  const contacts = useAppStore((s) => s.contacts)
  const invoices = useAppStore((s) => s.invoices)
  const transactions = useAppStore((s) => s.transactions)

  const [searchOpen, setSearchOpen] = useState(false)
  const [query, setQuery] = useState('')
  const [notifOpen, setNotifOpen] = useState(false)
  const [unread, setUnread] = useState(notifications.length)
  const searchRef = useRef<HTMLDivElement>(null)
  const notifRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    function onClick(e: MouseEvent) {
      if (searchRef.current && !searchRef.current.contains(e.target as Node)) setSearchOpen(false)
      if (notifRef.current && !notifRef.current.contains(e.target as Node)) setNotifOpen(false)
    }
    document.addEventListener('mousedown', onClick)
    return () => document.removeEventListener('mousedown', onClick)
  }, [])

  const results = useMemo(() => {
    const q = query.trim().toLowerCase()
    if (!q) return { contacts: [], invoices: [], transactions: [] }
    return {
      contacts: contacts.filter((c) => c.name.toLowerCase().includes(q) || c.phone.includes(q)).slice(0, 3),
      invoices: invoices.filter((i) => i.label.toLowerCase().includes(q)).slice(0, 3),
      transactions: transactions.filter((t) => t.label.toLowerCase().includes(q)).slice(0, 3),
    }
  }, [query, contacts, invoices, transactions])

  const hasResults = results.contacts.length + results.invoices.length + results.transactions.length > 0

  return (
    <header className="flex items-center justify-between px-6 py-6 md:px-8">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">{title}</h1>
        <p className="mt-0.5 text-sm text-slate-500">{subtitle ?? formatDateLong()}</p>
      </div>
      <div className="flex items-center gap-2">
        <div className="relative" ref={notifRef}>
          <button
            onClick={() => {
              setNotifOpen((v) => !v)
              setUnread(0)
            }}
            className="relative flex h-10 w-10 items-center justify-center rounded-full bg-white text-slate-500 shadow-card hover:text-slate-700"
          >
            <Bell className="h-[18px] w-[18px]" />
            {unread > 0 && <span className="absolute right-2.5 top-2.5 h-2 w-2 rounded-full bg-rose-500" />}
          </button>
          {notifOpen && (
            <div className="animate-pop-in absolute right-0 z-50 mt-2 w-80 rounded-xl border border-slate-100 bg-white p-2 shadow-xl">
              <p className="px-3 py-2 text-xs font-semibold uppercase tracking-wide text-slate-400">Notifications</p>
              {notifications.map((n) => (
                <div key={n.id} className="rounded-lg px-3 py-2.5 text-sm text-slate-600 hover:bg-slate-50">
                  {n.text}
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="relative" ref={searchRef}>
          {searchOpen ? (
            <div className="flex h-10 items-center gap-2 rounded-full border border-slate-200 bg-white px-3 shadow-card">
              <Search className="h-4 w-4 text-slate-400" />
              <input
                autoFocus
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder="Rechercher un contact, une facture..."
                className="w-48 text-sm outline-none placeholder:text-slate-400 sm:w-64"
              />
              <button
                onClick={() => {
                  setSearchOpen(false)
                  setQuery('')
                }}
              >
                <X className="h-4 w-4 text-slate-400" />
              </button>
            </div>
          ) : (
            <button
              onClick={() => setSearchOpen(true)}
              className="flex h-10 w-10 items-center justify-center rounded-full bg-white text-slate-500 shadow-card hover:text-slate-700"
            >
              <Search className="h-[18px] w-[18px]" />
            </button>
          )}

          {searchOpen && query && (
            <div className="animate-pop-in absolute right-0 z-50 mt-2 w-80 rounded-xl border border-slate-100 bg-white p-2 shadow-xl">
              {!hasResults && <p className="px-3 py-4 text-center text-sm text-slate-400">Aucun résultat</p>}
              {results.contacts.length > 0 && (
                <div className="mb-1">
                  <p className="px-3 py-1 text-[11px] font-semibold uppercase text-slate-400">Contacts</p>
                  {results.contacts.map((c) => (
                    <button
                      key={c.id}
                      onClick={() => {
                        navigate('/transferts/envoyer', { state: { contactId: c.id } })
                        setSearchOpen(false)
                        setQuery('')
                      }}
                      className="flex w-full items-center justify-between rounded-lg px-3 py-2 text-left text-sm text-slate-700 hover:bg-slate-50"
                    >
                      {c.name}
                      <span className="text-xs text-slate-400">{c.phone}</span>
                    </button>
                  ))}
                </div>
              )}
              {results.invoices.length > 0 && (
                <div className="mb-1">
                  <p className="px-3 py-1 text-[11px] font-semibold uppercase text-slate-400">Factures</p>
                  {results.invoices.map((inv) => (
                    <button
                      key={inv.id}
                      onClick={() => {
                        navigate('/factures')
                        setSearchOpen(false)
                        setQuery('')
                      }}
                      className="flex w-full items-center justify-between rounded-lg px-3 py-2 text-left text-sm text-slate-700 hover:bg-slate-50"
                    >
                      {inv.label}
                      <span className="text-xs text-slate-400">{formatCFA(inv.amount)}</span>
                    </button>
                  ))}
                </div>
              )}
              {results.transactions.length > 0 && (
                <div>
                  <p className="px-3 py-1 text-[11px] font-semibold uppercase text-slate-400">Transactions</p>
                  {results.transactions.map((t) => (
                    <button
                      key={t.id}
                      onClick={() => {
                        navigate('/portefeuille')
                        setSearchOpen(false)
                        setQuery('')
                      }}
                      className="flex w-full items-center justify-between rounded-lg px-3 py-2 text-left text-sm text-slate-700 hover:bg-slate-50"
                    >
                      {t.label}
                      <span className="text-xs text-slate-400">{formatCFA(t.amount)}</span>
                    </button>
                  ))}
                </div>
              )}
            </div>
          )}
        </div>
      </div>
    </header>
  )
}
