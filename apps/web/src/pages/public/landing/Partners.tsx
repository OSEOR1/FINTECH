import Reveal from '../components/Reveal'

const partners = [
  { code: 'FL', name: 'Flooz Moov', color: 'bg-amber-500' },
  { code: 'TM', name: 'T-Money', color: 'bg-sky-500' },
  { code: 'WV', name: 'Wave', color: 'bg-emerald-500' },
  { code: 'CE', name: 'CEET', color: 'bg-rose-500' },
  { code: 'YS', name: 'YAS Eau', color: 'bg-cyan-500' },
]

export default function Partners() {
  return (
    <section className="bg-white py-16">
      <div className="mx-auto max-w-6xl px-5 sm:px-8">
        <Reveal>
          <p className="text-center text-xs font-semibold uppercase tracking-[0.2em] text-slate-400">
            Connecté à vos services du quotidien
          </p>
        </Reveal>
        <div className="mt-9 flex flex-wrap items-center justify-center gap-x-10 gap-y-6">
          {partners.map((p, i) => (
            <Reveal key={p.code} delay={i * 60}>
              <div className="group flex cursor-default items-center gap-2.5 grayscale transition-all duration-300 hover:grayscale-0">
                <span
                  className={`flex h-7 w-7 items-center justify-center rounded-full text-[10px] font-bold text-white transition-transform duration-300 group-hover:scale-110 ${p.color}`}
                >
                  {p.code}
                </span>
                <span className="text-sm font-semibold text-slate-400 transition-colors duration-300 group-hover:text-slate-800">
                  {p.name}
                </span>
              </div>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  )
}
