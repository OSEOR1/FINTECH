import { useNavigate } from 'react-router-dom'
import { ArrowRight, ShieldCheck, Zap } from 'lucide-react'
import PlayStoreBadge from '../components/PlayStoreBadge'
import type { LandingMode } from './types'

const content: Record<
  LandingMode,
  {
    headline: [string, string]
    subtext: string
    primaryCta: string
    photo: string
    photoAlt: string
    widget: { eyebrow: string; value: string; action: string }
  }
> = {
  personal: {
    headline: ['Votre argent,', 'enfin simple.'],
    subtext:
      "Transferts, factures, recharge mobile money et crédit — tout dans une seule application, avec des frais fixes affichés avant chaque envoi.",
    primaryCta: 'Ouvrir un compte gratuit',
    photo: '/images/landing/hero-man-card.jpg',
    photoAlt: 'Un client easyExchange souriant, carte bancaire à la main',
    widget: { eyebrow: 'Solde disponible', value: '245 800 FCFA', action: 'Voir mon compte' },
  },
  business: {
    headline: ['Faites grandir', 'votre entreprise.'],
    subtext:
      "Donnez à vos clients une nouvelle façon de payer. easyExchange Entreprise encaisse le mobile money, les cartes et les virements, avec un tableau de bord complet pour votre équipe.",
    primaryCta: 'Créer un compte professionnel',
    photo: '/images/landing/business-team.jpg',
    photoAlt: 'Une équipe dirigeante togolaise en réunion',
    widget: { eyebrow: 'Paiements encaissés', value: '142 500 FCFA', action: 'Voir le tableau de bord' },
  },
}

export default function Hero({ mode }: { mode: LandingMode }) {
  const navigate = useNavigate()
  const c = content[mode]

  return (
    <section className="relative h-[820px] w-full overflow-hidden sm:h-[760px]">
      <img src={c.photo} alt={c.photoAlt} className="absolute inset-0 h-full w-full object-cover object-[center_30%]" />
      <div className="absolute inset-0 bg-gradient-to-b from-black/35 via-black/10 to-black/45" />
      <div className="absolute inset-0 bg-gradient-to-r from-black/30 via-transparent to-transparent" />

      <div className="relative mx-auto flex h-full max-w-6xl flex-col justify-center px-5 pt-16 sm:px-8">
        <h1 className="max-w-2xl text-[3.2rem] font-extrabold leading-[0.98] tracking-tight text-white sm:text-7xl lg:text-[5.5rem]">
          {c.headline[0]}
          <br />
          {c.headline[1]}
        </h1>
        <p className="mt-6 max-w-md text-lg leading-relaxed text-white/85">{c.subtext}</p>

        <div className="mt-8 flex flex-wrap items-center gap-4">
          <button
            onClick={() => navigate('/inscription', { state: { accountType: mode } })}
            className="group inline-flex items-center justify-center gap-2 rounded-full bg-slate-950 px-7 py-3.5 text-sm font-semibold text-white transition-all duration-200 hover:-translate-y-0.5 hover:shadow-xl hover:shadow-black/30"
          >
            {c.primaryCta}
            <ArrowRight className="h-4 w-4 transition-transform group-hover:translate-x-0.5" />
          </button>
          <PlayStoreBadge variant="light" />
        </div>
      </div>

      {/* Embedded account-preview widget, sitting inside the photo like on revolut.com */}
      <div className="absolute bottom-24 right-5 hidden w-64 rounded-3xl border border-white/25 bg-white/10 p-6 text-center backdrop-blur-md sm:right-8 sm:block lg:right-16">
        <p className="text-xs font-medium uppercase tracking-wide text-white/70">{c.widget.eyebrow}</p>
        <p className="mt-2 text-3xl font-extrabold text-white">{c.widget.value}</p>
        <button
          onClick={() => navigate('/inscription', { state: { accountType: mode } })}
          className="mt-4 w-full rounded-full bg-white px-4 py-2.5 text-sm font-semibold text-slate-900 transition-transform hover:-translate-y-0.5"
        >
          {c.widget.action}
        </button>
      </div>

      {/* Trust badges, bottom-left over the photo */}
      <div className="absolute bottom-6 left-5 flex flex-wrap gap-2.5 sm:left-8">
        <span className="inline-flex items-center gap-1.5 rounded-full bg-white/15 px-3.5 py-2 text-xs font-semibold text-white backdrop-blur-md">
          <ShieldCheck className="h-3.5 w-3.5" />
          Agréé et régulé au Togo
        </span>
        <span className="inline-flex items-center gap-1.5 rounded-full bg-white/15 px-3.5 py-2 text-xs font-semibold text-white backdrop-blur-md">
          <Zap className="h-3.5 w-3.5" />
          Transferts instantanés
        </span>
      </div>
    </section>
  )
}
