import { useEffect, useRef } from 'react'

interface PinPadProps {
  length?: number
  value: string
  onChange: (value: string) => void
  masked?: boolean
  autoFocus?: boolean
  error?: boolean
}

export default function PinPad({ length = 4, value, onChange, masked = true, autoFocus, error }: PinPadProps) {
  const inputsRef = useRef<Array<HTMLInputElement | null>>([])

  useEffect(() => {
    if (autoFocus) inputsRef.current[0]?.focus()
  }, [autoFocus])

  function handleChange(index: number, digit: string) {
    const clean = digit.replace(/\D/g, '')
    if (!clean) {
      const next = value.slice(0, index) + value.slice(index + 1)
      onChange(next)
      return
    }
    const chars = value.split('')
    chars[index] = clean[clean.length - 1]
    const next = chars.join('').slice(0, length)
    onChange(next)
    if (index < length - 1) inputsRef.current[index + 1]?.focus()
  }

  function handleKeyDown(index: number, e: React.KeyboardEvent<HTMLInputElement>) {
    if (e.key === 'Backspace' && !value[index] && index > 0) {
      inputsRef.current[index - 1]?.focus()
    }
  }

  return (
    <div className="flex gap-3">
      {Array.from({ length }).map((_, i) => (
        <input
          key={i}
          ref={(el) => {
            inputsRef.current[i] = el
          }}
          type={masked ? 'password' : 'text'}
          inputMode="numeric"
          maxLength={1}
          value={value[i] ?? ''}
          onChange={(e) => handleChange(i, e.target.value)}
          onKeyDown={(e) => handleKeyDown(i, e)}
          className={`h-14 w-14 rounded-xl border text-center text-lg font-semibold text-slate-900 outline-none transition-colors focus:border-brand-500 focus:ring-2 focus:ring-brand-100 ${
            error ? 'border-rose-400' : 'border-slate-200'
          }`}
        />
      ))}
    </div>
  )
}
