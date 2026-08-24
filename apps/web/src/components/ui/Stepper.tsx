import { Check } from 'lucide-react'

interface StepperProps {
  steps: string[]
  current: number
}

export default function Stepper({ steps, current }: StepperProps) {
  return (
    <div className="flex items-start">
      {steps.map((step, i) => {
        const index = i + 1
        const isDone = index < current
        const isActive = index === current
        return (
          <div key={step} className="flex flex-1 flex-col items-center last:flex-none">
            <div className="flex w-full items-center">
              <div
                className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-full text-xs font-semibold transition-colors ${
                  isDone
                    ? 'bg-emerald-500 text-white'
                    : isActive
                      ? 'bg-brand-600 text-white'
                      : 'bg-slate-100 text-slate-400'
                }`}
              >
                {isDone ? <Check className="h-4 w-4" /> : index}
              </div>
              {i < steps.length - 1 && (
                <div className={`mx-1 h-0.5 flex-1 rounded ${isDone ? 'bg-emerald-500' : 'bg-slate-100'}`} />
              )}
            </div>
            <span className={`mt-1.5 text-center text-[11px] font-medium ${isActive ? 'text-slate-900' : 'text-slate-400'}`}>
              {step}
            </span>
          </div>
        )
      })}
    </div>
  )
}
