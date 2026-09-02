import { CreditCard, Receipt, Send, ShieldCheck, Smartphone, Wallet } from 'lucide-react'
import Reveal from '../components/Reveal'

const features = [
  {
    icon: Send,
    title: 'Transferts instantanés',
    desc: "Envoyez de l'argent à vos proches en quelques secondes, frais fixes affichés à l'avance.",
    bg: 'bg-brand-600',
    text: 'text-white',
    iconBg: 'bg-white/15',
    span: 'sm:col-span-2',
  },
  {
    icon: Wallet,
    title: 'Recharge mobile money',
    desc: 'Flooz, T-Money ou Wave, directement depuis l\'application.',
    bg: 'bg-emerald-100',
    text: 'text-emerald-950',
    iconBg: 'bg-emerald-200/70',
    span: '',
  },
  {
    icon: Receipt,
    title: 'Paiement de factures',
    desc: 'CEET, eau, internet — réglées en un instant, sans faire la queue.',
    bg: 'bg-amber-100',
    text: 'text-amber-950',
    iconBg: 'bg-amber-200/70',
    span: '',
  },
  {
    icon: Smartphone,
    title: 'Crédit & forfaits',
    desc: 'Crédit de communication ou forfait data pour Togocel et Moov.',
    bg: 'bg-violet-100',
    text: 'text-violet-950',
    iconBg: 'bg-violet-200/70',
    span: '',
  },
  {
    icon: ShieldCheck,
    title: 'KYC & sécurité',
    desc: "Vérification par étapes, code PIN et authentification 2FA par SMS.",
    bg: 'bg-rose-100',
    text: 'text-rose-950',
    iconBg: 'bg-rose-200/70',
    span: '',
  },
  {
    icon: CreditCard,
    title: 'Retraits flexibles',
    desc: 'Vers mobile money ou compte bancaire, à tout moment.',
    bg: 'bg-sky-100',
    text: 'text-sky-950',
    iconBg: 'bg-sky-200/70',
    span: '',
  },
]

export default function Features() {
  return (
    <section id="fonctionnalites" className="bg-white py-24">
      <div className="mx-auto max-w-6xl px-5 sm:px-8">
        <Reveal className="max-w-xl">
          <h2 className="text-3xl font-extrabold tracking-tight text-slate-900 sm:text-4xl">
            Tout votre argent, dans une seule app
          </h2>
          <p className="mt-3 text-slate-600">
            easyExchange réunit tous les services financiers du quotidien, pensés pour aller vite et rester simples.
          </p>
        </Reveal>

        <div className="mt-12 grid grid-cols-1 gap-4 sm:grid-cols-3">
          {features.map((f, i) => (
            <Reveal key={f.title} delay={i * 70} className={f.span}>
              <div
                className={`group h-full rounded-3xl ${f.bg} p-6 transition-transform duration-300 hover:-translate-y-1`}
              >
                <div
                  className={`flex h-11 w-11 items-center justify-center rounded-xl ${f.iconBg} transition-transform duration-300 group-hover:scale-110 group-hover:rotate-3`}
                >
                  <f.icon className={`h-5 w-5 ${f.text}`} />
                </div>
                <p className={`mt-4 text-lg font-bold ${f.text}`}>{f.title}</p>
                <p className={`mt-1.5 text-sm ${f.text} ${f.bg === 'bg-brand-600' ? 'opacity-80' : 'opacity-70'}`}>
                  {f.desc}
                </p>
              </div>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  )
}
