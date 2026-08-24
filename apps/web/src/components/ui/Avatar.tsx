interface AvatarProps {
  initials: string
  size?: 'sm' | 'md' | 'lg'
  tone?: 'brand' | 'slate'
}

const sizeClasses: Record<NonNullable<AvatarProps['size']>, string> = {
  sm: 'h-9 w-9 text-xs',
  md: 'h-11 w-11 text-sm',
  lg: 'h-14 w-14 text-base',
}

const toneClasses: Record<NonNullable<AvatarProps['tone']>, string> = {
  brand: 'bg-brand-100 text-brand-700',
  slate: 'bg-slate-200 text-slate-700',
}

export default function Avatar({ initials, size = 'md', tone = 'slate' }: AvatarProps) {
  return (
    <div
      className={`flex shrink-0 items-center justify-center rounded-full font-semibold ${sizeClasses[size]} ${toneClasses[tone]}`}
    >
      {initials}
    </div>
  )
}
