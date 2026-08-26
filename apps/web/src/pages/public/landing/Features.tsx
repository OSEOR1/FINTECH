import { CreditCard, Receipt, Send, ShieldCheck, Smartphone, Wallet } from 'lucide-react'
import Reveal from '../components/Reveal'

const features = [
  {
    icon: Send,
    title: 'Transferts instantanés',
    desc: "Envoyez de l'argent à vos proches en quelques secondes, avec des frais fixes affichés à l'avance.",
    color: 'bg-emerald-50 text-emerald-600',
    ring: 'group-hover:ring-emerald-200',
  },
  {
    icon: Wallet,
    title: 'Recharge mobile money',
    desc: 'Rechargez votre compte via Flooz, T-Money ou Wave, directement depuis l\'application.',
    color: 'bg-brand-50 text-brand-600',
    ring: 'group-hover:ring-brand-200',
  },
  {
    icon: Receipt,
    title: 'Paiement de factures',
    desc: 'Réglez vos factures CEET, eau et internet en un instant, sans faire la queue.',
    color: 'bg-amber-50 text-amber-600',
    ring: 'group-hover:ring-amber-200',
  },
  {
    icon: Smartphone,
    title: 'Crédit & forfaits',
    desc: 'Achetez du crédit de communication ou un forfait data pour Togocel et Moov.',
    color: 'bg-indigo-50 text-indigo-600',
    ring: 'group-hover:ring-indigo-200',
  },
  {
    icon: ShieldCheck,
    title: 'KYC & sécurité',
    desc: "Vérification d'identité par étapes, code PIN et authentification 2FA par SMS.",
    color: 'bg-rose-50 text-rose-600',
    ring: 'group-hover:ring-rose-200',
  },
  {
    icon: CreditCard,
    title: 'Retraits flexibles',
    desc: 'Retirez vos fonds vers mobile money ou votre compte bancaire, à tout moment.',
    color: 'bg-sky-50 text-sky-600',
    ring: 'group-hover:ring-sky-200',
  },
]

export default function Features() {
  return (
    <section id="fonctionnalites" className="bg-slate-50 py-24">
      <div className="mx-auto max-w-6xl px-5 sm:px-8">
        <Reveal className="max-w-xl">
          <h2 className="text-3xl font-extrabold tracking-tight text-slate-900 sm:text-4xl">
            Tout votre argent, dans une seule app
          </h2>
          <p className="mt-3 text-slate-600">
            easyExchange réunit tous les services financiers du quotidien, pensés pour aller vite et rester simples.
          </p>
        </Reveal>

        <div className="mt-12 grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {features.map((f, i) => (
            <Reveal key={f.title} delay={i * 70}>
              <div
                className={`group h-full rounded-2xl border border-slate-100 bg-white p-6 ring-1 ring-transparent transition-all duration-300 hover:-translate-y-1 hover:border-transparent hover:shadow-xl hover:shadow-slate-200/60 ${f.ring}`}
              >
                <div
                  className={`flex h-11 w-11 items-center justify-center rounded-xl ${f.color} transition-transform duration-300 group-hover:scale-110 group-hover:rotate-3`}
                >
                  <f.icon className="h-5 w-5" />
                </div>
                <p className="mt-4 text-base font-semibold text-slate-900">{f.title}</p>
                <p className="mt-1.5 text-sm text-slate-500">{f.desc}</p>
              </div>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  )
}
