import { useNavigate } from 'react-router-dom'
import { ArrowRight } from 'lucide-react'
import GradientMesh from '../components/GradientMesh'
import Reveal from '../components/Reveal'
import type { LandingMode } from './types'

const copy: Record<LandingMode, { title: string; subtitle: string; cta: string }> = {
  personal: {
    title: 'Prêt à simplifier votre argent ?',
    subtitle: "Créez votre compte gratuitement en moins de deux minutes et profitez de tous nos services dès aujourd'hui.",
    cta: 'Créer un compte gratuit',
  },
  business: {
    title: 'Prêt à encaisser vos premiers paiements ?',
    subtitle: 'Ouvrez un compte professionnel easyExchange et commencez à accepter les paiements de vos clients.',
    cta: 'Créer un compte professionnel',
  },
}

export default function ClosingCta({ mode }: { mode: LandingMode }) {
  const navigate = useNavigate()
  const c = copy[mode]

  return (
    <section className="relative overflow-hidden bg-slate-50 py-24">
      <GradientMesh variant="light" />
      <Reveal className="relative mx-auto max-w-4xl px-5 text-center sm:px-8">
        <h2 className="text-3xl font-extrabold tracking-tight text-slate-900 sm:text-4xl">{c.title}</h2>
        <p className="mx-auto mt-3 max-w-md text-slate-600">{c.subtitle}</p>
        <button
          onClick={() => navigate('/inscription', { state: { accountType: mode } })}
          className="group mx-auto mt-8 inline-flex items-center justify-center gap-2 rounded-full bg-slate-900 px-8 py-3.5 text-sm font-semibold text-white transition-all duration-200 hover:-translate-y-0.5 hover:bg-brand-700 hover:shadow-lg hover:shadow-brand-600/25"
        >
          {c.cta}
          <ArrowRight className="h-4 w-4 transition-transform group-hover:translate-x-0.5" />
        </button>
      </Reveal>
    </section>
  )
}
