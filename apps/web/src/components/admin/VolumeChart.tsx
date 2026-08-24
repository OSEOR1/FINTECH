import { useState } from 'react'
import type { DailyVolumePoint } from '../../adminTypes'
import { formatAmount } from '../../lib/format'

export default function VolumeChart({ data, highlightDay }: { data: DailyVolumePoint[]; highlightDay?: number }) {
  const [hovered, setHovered] = useState<number | null>(null)
  const max = Math.max(...data.map((d) => d.amount))

  return (
    <div>
      <div className="flex h-44 items-stretch gap-2 sm:gap-3">
        {data.map((point) => {
          const isHighlight = point.day === highlightDay
          const isHovered = hovered === point.day
          const heightPct = Math.max(6, (point.amount / max) * 100)
          return (
            <div
              key={point.day}
              className="group relative flex flex-1 flex-col items-center justify-end"
              onMouseEnter={() => setHovered(point.day)}
              onMouseLeave={() => setHovered(null)}
            >
              {isHovered && (
                <div className="absolute -top-8 z-10 whitespace-nowrap rounded-lg bg-slate-900 px-2 py-1 text-[11px] font-medium text-white">
                  {formatAmount(point.amount)} FCFA
                </div>
              )}
              <div
                className={`w-full rounded-t-md transition-colors ${
                  isHighlight ? 'bg-brand-600' : isHovered ? 'bg-brand-300' : 'bg-brand-100'
                }`}
                style={{ height: `${heightPct}%` }}
              />
            </div>
          )
        })}
      </div>
      <div className="mt-2 flex gap-2 sm:gap-3">
        {data.map((point) => (
          <div key={point.day} className="flex-1 text-center">
            <span className={`text-xs ${point.day === highlightDay ? 'font-bold text-slate-900' : 'text-slate-400'}`}>
              {point.day}
            </span>
          </div>
        ))}
      </div>
    </div>
  )
}
