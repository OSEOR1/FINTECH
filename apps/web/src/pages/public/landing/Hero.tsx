import { useNavigate } from 'react-router-dom'
import { ArrowRight, Sparkles } from 'lucide-react'
import GradientMesh from '../components/GradientMesh'
import PhoneMockup from '../components/PhoneMockup'
import Reveal from '../components/Reveal'

export default function Hero() {
  const navigate = useNavigate()

  return (
    <section className="relative overflow-hidden bg-white">
      <GradientMesh variant="light" />

      <div className="relative mx-auto grid max-w-6xl grid-cols-1 items-center gap-16 px-5 pb-20 pt-16 sm:px-8 sm:pb-28 sm:pt-24 lg:grid-cols-2 lg:pt-28">
        <Reveal>
          <div className="mb-6 inline-flex items-center gap-2 rounded-full border border-slate-200 bg-white/80 px-3.5 py-1.5 text-xs font-semibold text-slate-600 shadow-sm backdrop-blur">
            <Sparkles className="h-3.5 w-3.5 text-brand-600" />
            Agréé et régulé au Togo
          </div>
          <h1 className="text-[2.75rem] font-extrabold leading-[1.05] tracking-tight text-slate-900 sm:text-6xl lg:text-[4rem]">
            L'infrastructure
            <br />
            <span className="bg-gradient-to-r from-brand-600 via-violet-600 to-fuchsia-500 bg-clip-text text-transparent">
              financière
            </span>{' '}
            de votre quotidien.
          </h1>
          <p className="mt-6 max-w-lg text-lg leading-relaxed text-slate-600">
            Transferts, factures, recharge mobile money et crédit — une seule application, des frais fixes affichés
            avant chaque envoi, et de l'argent qui arrive en quelques secondes.
          </p>
          <div className="mt-9 flex flex-col gap-3 sm:flex-row">
            <button
              onClick={() => navigate('/inscription')}
              className="group inline-flex items-center justify-center gap-2 rounded-full bg-slate-900 px-7 py-3.5 text-sm font-semibold text-white transition-all duration-200 hover:-translate-y-0.5 hover:bg-brand-700 hover:shadow-lg hover:shadow-brand-600/25"
            >
              Créer un compte gratuit
              <ArrowRight className="h-4 w-4 transition-transform group-hover:translate-x-0.5" />
            </button>
            <button
              onClick={() => navigate('/connexion')}
              className="inline-flex items-center justify-center rounded-full border border-slate-200 bg-white px-7 py-3.5 text-sm font-semibold text-slate-700 transition-colors duration-200 hover:border-slate-300 hover:bg-slate-50"
            >
              J'ai déjà un compte
            </button>
          </div>
          <p className="mt-6 text-xs text-slate-400">Sans frais d'ouverture · Aucune carte bancaire requise</p>
        </Reveal>

        <Reveal delay={150} className="relative flex justify-center lg:justify-end">
          <div className="pointer-events-none absolute -inset-10 -z-10 rounded-full bg-gradient-to-br from-brand-100 via-violet-50 to-transparent blur-2xl" />
          <PhoneMockup className="animate-float" />
          <div className="animate-float-slow absolute -left-10 -top-6 hidden w-40 rounded-2xl border border-slate-100 bg-white p-3.5 shadow-xl sm:block">
            <p className="text-[10px] font-semibold uppercase tracking-wide text-slate-400">Transfert envoyé</p>
            <p className="mt-1 text-base font-extrabold text-emerald-600">+25 000 FCFA</p>
            <p className="text-[10px] text-slate-400">Koffi Mensah · à l'instant</p>
          </div>
          <div className="animate-float absolute -right-4 bottom-16 hidden w-36 rounded-2xl border border-slate-100 bg-white p-3.5 shadow-xl sm:block">
            <p className="text-[10px] font-semibold uppercase tracking-wide text-slate-400">Frais fixes</p>
            <p className="mt-1 text-base font-extrabold text-slate-900">250 FCFA</p>
            <p className="text-[10px] text-slate-400">Quel que soit le montant</p>
          </div>
        </Reveal>
      </div>
    </section>
  )
}
