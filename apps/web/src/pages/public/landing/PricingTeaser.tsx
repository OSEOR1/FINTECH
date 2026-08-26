import { useMemo, useState } from 'react'
import { Check, X } from 'lucide-react'
import { transferFee } from '../../../data/mockData'
import { formatCFA } from '../../../lib/format'
import Reveal from '../components/Reveal'

const rows = [
  { label: 'Frais de transfert', us: '250 FCFA fixe', them: '2 à 5% du montant' },
  { label: 'Frais de retrait', us: '100 FCFA fixe', them: 'Variable, souvent élevé' },
  { label: 'Ouverture de compte', us: 'Gratuite', them: 'Frais de dossier' },
  { label: 'Délai de réception', us: 'Instantané', them: '24 à 48h' },
]

export default function PricingTeaser() {
  const [amount, setAmount] = useState('50000')
  const amountNum = Number(amount.replace(/\D/g, '')) || 0
  const total = useMemo(() => amountNum + transferFee, [amountNum])

  return (
    <section id="tarifs" className="bg-white py-24">
      <div className="mx-auto max-w-5xl px-5 sm:px-8">
        <Reveal className="text-center">
          <h2 className="text-3xl font-extrabold tracking-tight text-slate-900 sm:text-4xl">
            Des frais transparents, point final
          </h2>
          <p className="mx-auto mt-3 max-w-md text-slate-600">
            Pas de frais cachés, pas de pourcentage qui grimpe avec le montant. Vous savez toujours ce que vous payez.
          </p>
        </Reveal>

        <Reveal delay={100}>
          <div className="mx-auto mt-10 flex max-w-lg flex-col items-center gap-4 rounded-2xl border border-slate-100 bg-slate-50 p-5 sm:flex-row">
            <div className="w-full sm:flex-1">
              <label className="mb-1 block text-[11px] font-semibold uppercase tracking-wide text-slate-500">
                Montant envoyé
              </label>
              <div className="flex items-center gap-2 rounded-xl border border-slate-200 bg-white px-3 py-2.5">
                <input
                  value={amount}
                  onChange={(e) => setAmount(e.target.value.replace(/\D/g, ''))}
                  inputMode="numeric"
                  className="w-full bg-transparent text-sm font-bold text-slate-900 outline-none"
                />
                <span className="shrink-0 text-xs font-semibold text-slate-400">FCFA</span>
              </div>
            </div>
            <div className="hidden text-slate-300 sm:block">→</div>
            <div className="w-full sm:flex-1">
              <label className="mb-1 block text-[11px] font-semibold uppercase tracking-wide text-slate-500">
                Total débité
              </label>
              <div className="rounded-xl bg-brand-600 px-3 py-2.5 text-center text-sm font-bold text-white transition-transform duration-300 hover:scale-[1.02]">
                {formatCFA(total)}
              </div>
            </div>
          </div>
        </Reveal>

        <Reveal delay={180}>
          <div className="mt-10 overflow-hidden rounded-2xl border border-slate-100 bg-white">
            <div className="grid grid-cols-3 border-b border-slate-100 bg-slate-50 text-sm font-semibold text-slate-500">
              <div className="px-5 py-3.5">Service</div>
              <div className="px-5 py-3.5 text-brand-700">easyExchange</div>
              <div className="px-5 py-3.5">Méthodes classiques</div>
            </div>
            {rows.map((r, i) => (
              <div
                key={r.label}
                className={`grid grid-cols-3 text-sm transition-colors duration-200 hover:bg-slate-50 ${
                  i !== rows.length - 1 ? 'border-b border-slate-100' : ''
                }`}
              >
                <div className="px-5 py-4 font-medium text-slate-700">{r.label}</div>
                <div className="flex items-center gap-1.5 px-5 py-4 font-semibold text-emerald-600">
                  <Check className="h-4 w-4 shrink-0" />
                  {r.us}
                </div>
                <div className="flex items-center gap-1.5 px-5 py-4 text-slate-400">
                  <X className="h-4 w-4 shrink-0" />
                  {r.them}
                </div>
              </div>
            ))}
          </div>
        </Reveal>
      </div>
    </section>
  )
}
