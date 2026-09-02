import { CheckCircle2 } from 'lucide-react'
import PhoneMockup from '../components/PhoneMockup'
import PlayStoreBadge from '../components/PlayStoreBadge'
import Reveal from '../components/Reveal'

const points = ['Suivez votre solde et vos transactions en direct', 'Envoyez de l\'argent en quelques secondes', 'Recevez une alerte à chaque mouvement']

export default function AppShowcase() {
  return (
    <section className="relative overflow-hidden bg-white py-24">
      <div className="mx-auto grid max-w-6xl grid-cols-1 items-center gap-14 px-5 sm:px-8 lg:grid-cols-2">
        <Reveal className="flex justify-center lg:order-2 lg:justify-end">
          <div className="relative">
            <div className="pointer-events-none absolute -inset-10 -z-10 rounded-full bg-gradient-to-br from-brand-50 via-violet-50 to-transparent blur-2xl" />
            <PhoneMockup className="animate-float" />
          </div>
        </Reveal>

        <Reveal delay={100} className="lg:order-1">
          <h2 className="text-3xl font-extrabold tracking-tight text-slate-900 sm:text-4xl">
            easyExchange dans votre poche
          </h2>
          <p className="mt-4 max-w-md text-slate-600">
            Toutes les fonctionnalités du site, pensées pour votre téléphone. L'application Android sera bientôt
            disponible sur Google Play.
          </p>

          <ul className="mt-7 space-y-3">
            {points.map((p) => (
              <li key={p} className="flex items-center gap-2.5 text-sm text-slate-700">
                <CheckCircle2 className="h-4 w-4 shrink-0 text-emerald-500" />
                {p}
              </li>
            ))}
          </ul>

          <div className="mt-8">
            <PlayStoreBadge />
          </div>
        </Reveal>
      </div>
    </section>
  )
}
