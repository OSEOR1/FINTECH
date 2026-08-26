import { useCountUp } from '../components/useCountUp'
import Reveal from '../components/Reveal'

const stats = [
  { target: 4800, suffix: '+', label: 'Utilisateurs actifs' },
  { target: 84, suffix: 'M+', label: 'FCFA transférés / mois' },
  { target: 250, suffix: '', label: 'FCFA de frais fixes' },
  { target: 5, suffix: 's', label: 'Pour recevoir un transfert' },
]

function StatItem({ target, prefix = '', suffix = '', label }: { target: number; prefix?: string; suffix?: string; label: string }) {
  const { ref, value } = useCountUp(target)
  return (
    <div ref={ref} className="text-center lg:text-left">
      <p className="text-4xl font-extrabold tracking-tight text-slate-900 sm:text-5xl">
        {prefix}
        {value.toLocaleString('fr-FR')}
        {suffix}
      </p>
      <p className="mt-2 text-sm text-slate-500">{label}</p>
    </div>
  )
}

export default function TrustStats() {
  return (
    <section className="border-y border-slate-100 bg-white">
      <div className="mx-auto grid max-w-6xl grid-cols-2 gap-10 px-5 py-16 sm:px-8 lg:grid-cols-4">
        {stats.map((s, i) => (
          <Reveal key={s.label} delay={i * 80}>
            <StatItem target={s.target} suffix={s.suffix} label={s.label} />
          </Reveal>
        ))}
      </div>
    </section>
  )
}
