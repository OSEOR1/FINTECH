import { Lock, ShieldCheck, Smartphone } from 'lucide-react'
import GradientMesh from '../components/GradientMesh'
import Reveal from '../components/Reveal'

const points = [
  { icon: Lock, title: 'Code PIN à 4 chiffres', desc: 'Requis pour valider chaque transaction sensible.' },
  { icon: Smartphone, title: 'Authentification 2FA', desc: 'Code de vérification envoyé par SMS à chaque connexion sensible.' },
  { icon: ShieldCheck, title: 'Vérification KYC par étapes', desc: 'Des plafonds adaptés à votre niveau de vérification.' },
]

export default function SecurityBand() {
  return (
    <section id="securite" className="relative overflow-hidden bg-slate-950 py-24">
      <GradientMesh variant="dark" />
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_center,_transparent_0%,_rgba(2,6,23,0.6)_70%)]" />

      <div className="relative mx-auto max-w-6xl px-5 sm:px-8">
        <div className="grid grid-cols-1 gap-14 lg:grid-cols-2 lg:items-center">
          <Reveal>
            <h2 className="text-3xl font-extrabold tracking-tight text-white sm:text-4xl">
              Votre argent, sous haute protection
            </h2>
            <p className="mt-3 max-w-md text-slate-300">
              easyExchange est agréé et régulé. Chaque compte est protégé par plusieurs couches de sécurité pour vous
              garantir une tranquillité totale.
            </p>
            <div className="mt-9 space-y-6">
              {points.map((p) => (
                <div key={p.title} className="group flex gap-4">
                  <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-white/10 text-brand-300 ring-1 ring-white/10 transition-all duration-300 group-hover:bg-white/15 group-hover:ring-white/20">
                    <p.icon className="h-5 w-5" />
                  </div>
                  <div>
                    <p className="text-sm font-semibold text-white">{p.title}</p>
                    <p className="mt-0.5 text-sm text-slate-400">{p.desc}</p>
                  </div>
                </div>
              ))}
            </div>
          </Reveal>

          <Reveal delay={150}>
            <div className="group relative rounded-3xl border border-white/10 bg-white/[0.03] p-8 backdrop-blur-sm transition-all duration-500 hover:border-white/20 sm:p-10">
              <div className="pointer-events-none absolute -inset-px rounded-3xl bg-gradient-to-br from-brand-500/20 via-transparent to-fuchsia-500/10 opacity-0 transition-opacity duration-500 group-hover:opacity-100" />
              <ShieldCheck className="h-9 w-9 text-brand-300" />
              <p className="mt-5 text-xl font-bold text-white">Compte vérifié — Niveau intermédiaire</p>
              <p className="mt-2 text-sm text-slate-400">
                CNI ou passeport vérifié, dépôt jusqu'à 500 000 FCFA / jour, transferts et retraits illimités.
              </p>
              <div className="mt-6 h-px bg-white/10" />
              <div className="mt-6 flex items-center justify-between text-sm">
                <span className="text-slate-400">Plafond journalier</span>
                <span className="font-bold text-white">500 000 FCFA</span>
              </div>
            </div>
          </Reveal>
        </div>
      </div>
    </section>
  )
}
