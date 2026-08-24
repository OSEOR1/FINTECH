import type { ReactNode } from 'react'

interface IconTileProps {
  children: ReactNode
  color?: string
  textColor?: string
  size?: 'sm' | 'md' | 'lg'
  rounded?: 'xl' | 'full'
}

const sizeClasses: Record<NonNullable<IconTileProps['size']>, string> = {
  sm: 'h-9 w-9',
  md: 'h-11 w-11',
  lg: 'h-14 w-14',
}

export default function IconTile({
  children,
  color = 'bg-slate-100',
  textColor = 'text-slate-600',
  size = 'md',
  rounded = 'xl',
}: IconTileProps) {
  return (
    <div
      className={`flex shrink-0 items-center justify-center ${sizeClasses[size]} ${color} ${textColor} ${
        rounded === 'full' ? 'rounded-full' : 'rounded-2xl'
      }`}
    >
      {children}
    </div>
  )
}
