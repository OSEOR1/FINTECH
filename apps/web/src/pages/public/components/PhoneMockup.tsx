import { ArrowDownLeft, ArrowUpRight, Bolt, Plus, Send } from 'lucide-react'

/**
 * A hand-drawn (CSS only, no image assets) phone frame previewing the app —
 * Stripe-style "product visual" floating beside the hero copy.
 */
export default function PhoneMockup({ className = '' }: { className?: string }) {
  return (
    <div className={`relative mx-auto w-[260px] rounded-[2.5rem] border-[8px] border-slate-900 bg-slate-900 shadow-2xl sm:w-[280px] ${className}`}>
      <div className="absolute left-1/2 top-0 z-10 h-5 w-24 -translate-x-1/2 rounded-b-2xl bg-slate-900" />
      <div className="overflow-hidden rounded-[2rem] bg-slate-50">
        <div className="flex items-center justify-between px-5 pb-2 pt-3 text-[10px] font-semibold text-slate-500">
          <span>9:41</span>
          <span className="flex items-center gap-1">
            <span className="h-1.5 w-1.5 rounded-full bg-slate-400" />
            <span className="h-1.5 w-1.5 rounded-full bg-slate-400" />
          </span>
        </div>

        <div className="px-4 pb-5">
          <p className="text-[11px] font-medium text-slate-500">Solde disponible</p>
          <p className="mt-0.5 text-2xl font-extrabold text-slate-900">245 800 <span className="text-xs font-semibold text-slate-400">FCFA</span></p>

          <div className="mt-4 rounded-2xl bg-gradient-to-br from-brand-600 via-brand-700 to-brand-900 p-4 shadow-lg shadow-brand-900/20">
            <div className="flex items-center justify-between text-white">
              <span className="text-[10px] font-medium text-white/70">N° EX-2026-004471</span>
              <span className="rounded-full bg-white/15 px-2 py-0.5 text-[9px] font-semibold">Vérifié</span>
            </div>
            <div className="mt-3 grid grid-cols-4 gap-2">
              {[Plus, Send, ArrowDownLeft, Bolt].map((Icon, i) => (
                <div key={i} className="flex flex-col items-center gap-1">
                  <div className="flex h-7 w-7 items-center justify-center rounded-full bg-white/15">
                    <Icon className="h-3.5 w-3.5 text-white" />
                  </div>
                </div>
              ))}
            </div>
          </div>

          <div className="mt-4 space-y-2.5">
            {[
              { icon: ArrowDownLeft, label: 'Recharge Wave', amount: '+100 000', tone: 'text-emerald-600', bg: 'bg-emerald-50' },
              { icon: ArrowUpRight, label: 'Transfert Koffi M.', amount: '-15 000', tone: 'text-slate-900', bg: 'bg-rose-50' },
              { icon: Bolt, label: 'Facture CEET', amount: '-12 500', tone: 'text-slate-900', bg: 'bg-amber-50' },
            ].map((row, i) => (
              <div key={i} className="flex items-center gap-2.5 rounded-xl bg-white p-2.5 shadow-sm">
                <div className={`flex h-7 w-7 items-center justify-center rounded-lg ${row.bg}`}>
                  <row.icon className="h-3.5 w-3.5 text-slate-700" />
                </div>
                <span className="flex-1 text-[10.5px] font-semibold text-slate-700">{row.label}</span>
                <span className={`text-[10.5px] font-bold ${row.tone}`}>{row.amount}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  )
}
