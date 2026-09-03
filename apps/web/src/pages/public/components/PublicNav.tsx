import { useEffect, useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { Menu, Wallet2, X } from 'lucide-react'
import type { LandingMode } from '../landing/types'

const links = [
  { label: 'Fonctionnalités', href: '/#fonctionnalites' },
  { label: 'Entreprise', href: '/#entreprise' },
  { label: 'Tarifs', href: '/#tarifs' },
]

interface PublicNavProps {
  mode?: LandingMode
  onModeChange?: (mode: LandingMode) => void
  /** True on the landing page: the nav starts transparent, floating over
   * the full-bleed hero photo, and turns solid white once the user scrolls
   * past it — mirroring revolut.com's hero nav. */
  overlay?: boolean
}

export default function PublicNav({ mode, onModeChange, overlay = false }: PublicNavProps) {
  const navigate = useNavigate()
  const [open, setOpen] = useState(false)
  const [scrolled, setScrolled] = useState(!overlay)

  useEffect(() => {
    if (!overlay) return
    function onScroll() {
      setScrolled(window.scrollY > 420)
    }
    onScroll()
    window.addEventListener('scroll', onScroll, { passive: true })
    return () => window.removeEventListener('scroll', onScroll)
  }, [overlay])

  const transparent = overlay && !scrolled && !open

  return (
    <header
      className={`z-50 w-full transition-colors duration-300 ${overlay ? 'fixed top-0' : 'sticky top-0'} ${
        transparent ? 'bg-transparent' : 'border-b border-slate-100 bg-white/90 backdrop-blur-md'
      }`}
    >
      <div className="mx-auto flex h-16 max-w-6xl items-center justify-between gap-4 px-5 sm:px-8">
        <div className="flex items-center gap-5">
          <Link to="/" className="group flex shrink-0 items-center gap-2.5">
            <div
              className={`flex h-8 w-8 items-center justify-center rounded-lg transition-colors duration-300 group-hover:scale-105 group-hover:rotate-3 ${
                transparent ? 'bg-white/20 text-white' : 'bg-brand-600 text-white'
              }`}
            >
              <Wallet2 className="h-4 w-4" />
            </div>
            <span className={`text-[15px] font-bold transition-colors duration-300 ${transparent ? 'text-white' : 'text-slate-900'}`}>
              easyExchange
            </span>
          </Link>

          {mode && onModeChange && (
            <div
              className={`hidden items-center gap-0.5 rounded-full p-1 transition-colors duration-300 sm:flex ${
                transparent ? 'bg-white/15 backdrop-blur-sm' : 'bg-slate-100'
              }`}
            >
              <button
                onClick={() => onModeChange('personal')}
                className={`rounded-full px-3.5 py-1.5 text-xs font-semibold transition-colors duration-200 ${
                  mode === 'personal'
                    ? transparent
                      ? 'bg-white text-slate-900'
                      : 'bg-white text-slate-900 shadow-sm'
                    : transparent
                      ? 'text-white/80 hover:text-white'
                      : 'text-slate-500 hover:text-slate-700'
                }`}
              >
                Particulier
              </button>
              <button
                onClick={() => onModeChange('business')}
                className={`rounded-full px-3.5 py-1.5 text-xs font-semibold transition-colors duration-200 ${
                  mode === 'business'
                    ? transparent
                      ? 'bg-white text-slate-900'
                      : 'bg-white text-slate-900 shadow-sm'
                    : transparent
                      ? 'text-white/80 hover:text-white'
                      : 'text-slate-500 hover:text-slate-700'
                }`}
              >
                Entreprise
              </button>
            </div>
          )}
        </div>

        <nav className="hidden items-center gap-8 lg:flex">
          {links.map((l) => (
            <a
              key={l.href}
              href={l.href}
              className={`group relative text-sm font-medium transition-colors duration-300 ${
                transparent ? 'text-white/90 hover:text-white' : 'text-slate-600 hover:text-slate-900'
              }`}
            >
              {l.label}
              <span
                className={`absolute -bottom-1 left-0 h-px w-0 transition-all duration-300 group-hover:w-full ${
                  transparent ? 'bg-white' : 'bg-slate-900'
                }`}
              />
            </a>
          ))}
        </nav>

        <div className="hidden items-center gap-3 md:flex">
          <button
            onClick={() => navigate('/connexion')}
            className={`rounded-full px-4 py-2 text-sm font-semibold transition-colors duration-300 ${
              transparent ? 'text-white hover:bg-white/10' : 'text-slate-700 hover:bg-slate-100'
            }`}
          >
            Se connecter
          </button>
          <button
            onClick={() => navigate('/inscription', { state: mode ? { accountType: mode } : undefined })}
            className={`rounded-full px-4 py-2 text-sm font-semibold transition-all duration-200 hover:-translate-y-0.5 ${
              transparent
                ? 'bg-white text-slate-900 hover:shadow-md hover:shadow-black/10'
                : 'bg-brand-600 text-white hover:bg-brand-700 hover:shadow-md hover:shadow-brand-600/25'
            }`}
          >
            Créer un compte
          </button>
        </div>

        <button
          onClick={() => setOpen((v) => !v)}
          className={`p-2 transition-colors duration-300 md:hidden ${transparent ? 'text-white' : 'text-slate-700'}`}
        >
          {open ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
        </button>
      </div>

      {open && (
        <div className="animate-fade-in border-t border-slate-100 bg-white px-5 py-4 md:hidden">
          {mode && onModeChange && (
            <div className="mb-4 flex items-center gap-0.5 rounded-full bg-slate-100 p-1">
              <button
                onClick={() => onModeChange('personal')}
                className={`flex-1 rounded-full px-3.5 py-2 text-xs font-semibold transition-colors ${
                  mode === 'personal' ? 'bg-white text-slate-900 shadow-sm' : 'text-slate-500'
                }`}
              >
                Particulier
              </button>
              <button
                onClick={() => onModeChange('business')}
                className={`flex-1 rounded-full px-3.5 py-2 text-xs font-semibold transition-colors ${
                  mode === 'business' ? 'bg-white text-slate-900 shadow-sm' : 'text-slate-500'
                }`}
              >
                Entreprise
              </button>
            </div>
          )}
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
              onClick={() => navigate('/inscription', { state: mode ? { accountType: mode } : undefined })}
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
