import { useNavigate } from 'react-router-dom'
import { ArrowRight, BarChart3, Plug, Users } from 'lucide-react'
import Reveal from '../components/Reveal'

const points = [
  {
    icon: BarChart3,
    title: 'Un tableau de bord complet',
    desc: 'Suivez chaque paiement encaissé, vos statistiques de vente et vos remboursements en temps réel.',
  },
  {
    icon: Users,
    title: 'Toute votre équipe, un seul compte',
    desc: 'Ajoutez vos employés avec des accès distincts, sans jamais partager vos identifiants.',
  },
  {
    icon: Plug,
    title: 'Intégration simple',
    desc: 'Une API claire pour brancher easyExchange à votre caisse, votre site ou votre application.',
  },
]

export default function BusinessSection() {
  const navigate = useNavigate()

  return (
    <section id="entreprise" className="bg-slate-50 py-24">
      <div className="mx-auto max-w-6xl px-5 sm:px-8">
        <div className="grid grid-cols-1 gap-14 lg:grid-cols-2 lg:items-center">
          <Reveal className="order-2 lg:order-1">
            <div className="mb-5 inline-flex items-center gap-2 rounded-full bg-brand-50 px-3.5 py-1.5 text-xs font-semibold text-brand-700">
              Pour les professionnels
            </div>
            <h2 className="text-3xl font-extrabold tracking-tight text-slate-900 sm:text-4xl">
              Acceptez les paiements de vos clients, en toute simplicité
            </h2>
            <p className="mt-4 max-w-lg text-slate-600">
              easyExchange n'est pas réservé aux particuliers : commerçants, indépendants et entreprises l'utilisent
              aussi pour encaisser leurs clients — mobile money, carte bancaire ou virement — et gérer leur activité
              depuis un seul endroit.
            </p>

            <div className="mt-8 space-y-6">
              {points.map((p) => (
                <div key={p.title} className="flex gap-4">
                  <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-white text-brand-600 shadow-sm">
                    <p.icon className="h-5 w-5" />
                  </div>
                  <div>
                    <p className="text-sm font-semibold text-slate-900">{p.title}</p>
                    <p className="mt-0.5 text-sm text-slate-500">{p.desc}</p>
                  </div>
                </div>
              ))}
            </div>

            <button
              onClick={() => navigate('/inscription', { state: { accountType: 'business' } })}
              className="group mt-9 inline-flex items-center justify-center gap-2 rounded-full bg-slate-900 px-7 py-3.5 text-sm font-semibold text-white transition-all duration-200 hover:-translate-y-0.5 hover:bg-brand-700 hover:shadow-lg hover:shadow-brand-600/25"
            >
              Créer un compte professionnel
              <ArrowRight className="h-4 w-4 transition-transform group-hover:translate-x-0.5" />
            </button>
          </Reveal>

          <Reveal delay={150} className="order-1 lg:order-2">
            <div className="relative">
              <div className="aspect-[4/5] w-full overflow-hidden rounded-[2rem] shadow-2xl shadow-slate-300/50">
                <img
                  src="/images/landing/card-payment-terminal.jpg"
                  alt="Un client réglant sans contact avec sa carte bancaire"
                  className="h-full w-full object-cover"
                />
              </div>
              <div className="animate-float-slow absolute -bottom-8 -left-6 hidden w-52 overflow-hidden rounded-2xl border border-slate-100 bg-white shadow-xl sm:block">
                <div className="h-24 w-full overflow-hidden">
                  <img
                    src="/images/landing/market-woman-phone.jpg"
                    alt="Une commerçante togolaise dans sa boutique"
                    className="h-full w-full object-cover"
                  />
                </div>
                <div className="p-3">
                  <p className="text-xs font-semibold text-slate-900">« Mes clients paient en un instant. »</p>
                  <p className="mt-0.5 text-[11px] text-slate-400">Adjo, commerçante à Lomé</p>
                </div>
              </div>
            </div>
          </Reveal>
        </div>
      </div>
    </section>
  )
}
