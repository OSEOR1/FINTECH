import { Wallet2 } from 'lucide-react'
import PlayStoreBadge from './PlayStoreBadge'

const columns = [
  {
    title: 'Particuliers',
    links: ['Transferts', 'Recharge mobile money', 'Paiement de factures', 'Crédit & forfaits'],
  },
  {
    title: 'Entreprises',
    links: ['Encaisser des paiements', 'Comptes multi-utilisateurs', 'API & intégrations', 'Tarifs professionnels'],
  },
  {
    title: 'Entreprise',
    links: ['À propos', 'Carrières', 'Presse', 'Contact'],
  },
]

export default function PublicFooter() {
  return (
    <footer className="bg-slate-950">
      <div className="mx-auto max-w-6xl px-5 py-16 sm:px-8">
        <div className="grid grid-cols-1 gap-10 sm:grid-cols-2 lg:grid-cols-5">
          <div className="lg:col-span-2">
            <div className="flex items-center gap-2">
              <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-brand-600 text-white">
                <Wallet2 className="h-4 w-4" />
              </div>
              <span className="text-[15px] font-bold text-white">easyExchange</span>
            </div>
            <p className="mt-3 max-w-[260px] text-sm text-slate-400">
              L'argent mobile, en plus simple. Pour les particuliers comme pour les entreprises.
            </p>
            <div className="mt-5">
              <PlayStoreBadge variant="light" />
            </div>
          </div>
          {columns.map((col) => (
            <div key={col.title}>
              <p className="text-sm font-semibold text-white">{col.title}</p>
              <ul className="mt-3 space-y-2.5">
                {col.links.map((l) => (
                  <li key={l}>
                    <span className="cursor-pointer text-sm text-slate-400 transition-colors duration-200 hover:text-white">
                      {l}
                    </span>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>
        <div className="mt-14 flex flex-col items-center justify-between gap-4 border-t border-white/10 pt-6 sm:flex-row">
          <p className="text-xs text-slate-500">© 2026 easyExchange SA. Tous droits réservés. Togo.</p>
          <p className="text-xs text-slate-500">easyExchange est un service financier agréé et régulé.</p>
        </div>
      </div>
    </footer>
  )
}
