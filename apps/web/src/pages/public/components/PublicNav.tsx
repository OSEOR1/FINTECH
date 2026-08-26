import { useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { Menu, Wallet2, X } from 'lucide-react'

const links = [
  { label: 'Fonctionnalités', href: '/#fonctionnalites' },
  { label: 'Tarifs', href: '/#tarifs' },
  { label: 'Sécurité', href: '/#securite' },
]

export default function PublicNav() {
  const navigate = useNavigate()
  const [open, setOpen] = useState(false)

  return (
    <header className="sticky top-0 z-40 border-b border-slate-100 bg-white/80 backdrop-blur-md">
      <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-5 sm:px-8">
        <Link to="/" className="group flex items-center gap-2.5">
          <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-brand-600 text-white transition-transform duration-300 group-hover:scale-105 group-hover:rotate-3">
            <Wallet2 className="h-4 w-4" />
          </div>
          <span className="text-[15px] font-bold text-slate-900">easyExchange</span>
        </Link>

        <nav className="hidden items-center gap-8 md:flex">
          {links.map((l) => (
            <a key={l.href} href={l.href} className="group relative text-sm font-medium text-slate-600 hover:text-slate-900">
              {l.label}
              <span className="absolute -bottom-1 left-0 h-px w-0 bg-slate-900 transition-all duration-300 group-hover:w-full" />
            </a>
          ))}
        </nav>

        <div className="hidden items-center gap-3 md:flex">
          <button
            onClick={() => navigate('/connexion')}
            className="rounded-full px-4 py-2 text-sm font-semibold text-slate-700 transition-colors duration-200 hover:bg-slate-100"
          >
            Se connecter
          </button>
          <button
            onClick={() => navigate('/inscription')}
            className="rounded-full bg-brand-600 px-4 py-2 text-sm font-semibold text-white transition-all duration-200 hover:-translate-y-0.5 hover:bg-brand-700 hover:shadow-md hover:shadow-brand-600/25"
          >
            Créer un compte
          </button>
        </div>

        <button onClick={() => setOpen((v) => !v)} className="p-2 text-slate-700 md:hidden">
          {open ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
        </button>
      </div>

      {open && (
        <div className="animate-fade-in border-t border-slate-100 bg-white px-5 py-4 md:hidden">
          <nav className="flex flex-col gap-3">
            {links.map((l) => (
              <a key={l.href} href={l.href} onClick={() => setOpen(false)} className="text-sm font-medium text-slate-600">
                {l.label}
              </a>
            ))}
          </nav>
          <div className="mt-4 flex flex-col gap-2">
            <button
              onClick={() => navigate('/connexion')}
              className="rounded-full border border-slate-200 px-4 py-2.5 text-sm font-semibold text-slate-700"
            >
              Se connecter
            </button>
            <button
              onClick={() => navigate('/inscription')}
              className="rounded-full bg-brand-600 px-4 py-2.5 text-sm font-semibold text-white"
            >
              Créer un compte
            </button>
          </div>
        </div>
      )}
    </header>
  )
}
