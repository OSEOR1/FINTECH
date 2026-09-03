import { CheckCircle2, Info, X, XCircle } from 'lucide-react'
import { useT } from '../../i18n/I18nContext'

export interface ToastItem {
  id: string
  title: string
  description?: string
  tone: 'success' | 'error' | 'info'
}

const toneStyles = {
  success: { icon: CheckCircle2, iconColor: 'text-emerald-500' },
  error: { icon: XCircle, iconColor: 'text-rose-500' },
  info: { icon: Info, iconColor: 'text-brand-500' },
}

export default function ToastList({ toasts, onDismiss }: { toasts: ToastItem[]; onDismiss: (id: string) => void }) {
  const t = useT()
  if (toasts.length === 0) return null

  return (
    <div className="pointer-events-none fixed inset-x-0 top-4 z-[100] flex flex-col items-center gap-2 px-4 sm:items-end sm:right-4 sm:left-auto">
      {toasts.map((toast) => {
        const { icon: Icon, iconColor } = toneStyles[toast.tone]
        return (
          <div
            key={toast.id}
            className="animate-toast-in pointer-events-auto flex w-full max-w-sm items-start gap-3 rounded-xl border border-slate-100 bg-white p-4 shadow-lg"
          >
            <Icon className={`mt-0.5 h-5 w-5 shrink-0 ${iconColor}`} />
            <div className="flex-1">
              <p className="text-sm font-semibold text-slate-900">{t(toast.title)}</p>
              {toast.description && <p className="mt-0.5 text-xs text-slate-500">{t(toast.description)}</p>}
            </div>
            <button onClick={() => onDismiss(toast.id)} className="text-slate-300 hover:text-slate-500">
              <X className="h-4 w-4" />
            </button>
          </div>
        )
      })}
    </div>
  )
}
