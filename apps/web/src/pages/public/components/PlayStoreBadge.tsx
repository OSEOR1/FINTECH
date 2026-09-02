import { useEffect, useState } from 'react'
import { Play } from 'lucide-react'

interface PlayStoreBadgeProps {
  variant?: 'dark' | 'light'
  className?: string
}

/**
 * A Google Play–style download badge. The Android app isn't published yet,
 * so this never links out — it shows an honest "coming soon" tooltip
 * instead of a broken/fake store listing.
 */
export default function PlayStoreBadge({ variant = 'dark', className = '' }: PlayStoreBadgeProps) {
  const [showTooltip, setShowTooltip] = useState(false)

  useEffect(() => {
    if (!showTooltip) return
    const t = setTimeout(() => setShowTooltip(false), 3200)
    return () => clearTimeout(t)
  }, [showTooltip])

  const isDark = variant === 'dark'

  return (
    <div className={`relative inline-block ${className}`}>
      <button
        type="button"
        onClick={() => setShowTooltip(true)}
        className={`group flex items-center gap-2.5 rounded-xl border px-4 py-2.5 transition-all duration-200 hover:-translate-y-0.5 ${
          isDark
            ? 'border-white/15 bg-slate-950 text-white hover:bg-slate-900'
            : 'border-slate-200 bg-white text-slate-900 hover:bg-slate-50'
        }`}
      >
        <span
          className={`flex h-7 w-7 shrink-0 items-center justify-center rounded-md ${
            isDark ? 'bg-white/10' : 'bg-slate-100'
          }`}
        >
          <Play className={`h-3.5 w-3.5 ${isDark ? 'text-white' : 'text-slate-900'} fill-current`} />
        </span>
        <span className="text-left leading-tight">
          <span className={`block text-[9px] uppercase tracking-wide ${isDark ? 'text-white/60' : 'text-slate-500'}`}>
            Bientôt disponible sur
          </span>
          <span className="block text-sm font-bold">Google Play</span>
        </span>
      </button>

      {showTooltip && (
        <div className="animate-pop-in absolute left-1/2 top-full z-20 mt-2 w-64 -translate-x-1/2 rounded-xl border border-slate-100 bg-white p-3 text-center text-xs font-medium text-slate-600 shadow-xl">
          L'application Android easyExchange arrive prochainement sur Google Play.
          <div className="absolute -top-1.5 left-1/2 h-3 w-3 -translate-x-1/2 rotate-45 border-l border-t border-slate-100 bg-white" />
        </div>
      )}
    </div>
  )
}
