interface GradientMeshProps {
  variant?: 'light' | 'dark'
  className?: string
}

/**
 * Slow-drifting blurred color blobs, à la Stripe's homepage mesh gradients.
 * Purely CSS (radial-gradient blobs + keyframe drift) — no images, no JS.
 */
export default function GradientMesh({ variant = 'light', className = '' }: GradientMeshProps) {
  const blobs =
    variant === 'dark'
      ? [
          { cls: 'animate-mesh-1', pos: '-top-32 -left-24', size: 'h-[26rem] w-[26rem]', color: 'bg-brand-500/40' },
          { cls: 'animate-mesh-2', pos: '-top-10 right-[-8rem]', size: 'h-[24rem] w-[24rem]', color: 'bg-fuchsia-500/30' },
          { cls: 'animate-mesh-3', pos: 'bottom-[-10rem] left-1/3', size: 'h-[22rem] w-[22rem]', color: 'bg-cyan-400/25' },
        ]
      : [
          { cls: 'animate-mesh-1', pos: '-top-24 -left-16', size: 'h-[24rem] w-[24rem]', color: 'bg-brand-200/60' },
          { cls: 'animate-mesh-2', pos: '-top-16 right-[-6rem]', size: 'h-[22rem] w-[22rem]', color: 'bg-violet-200/50' },
          { cls: 'animate-mesh-3', pos: 'bottom-[-8rem] left-1/4', size: 'h-[20rem] w-[20rem]', color: 'bg-emerald-100/60' },
        ]

  return (
    <div className={`pointer-events-none absolute inset-0 overflow-hidden ${className}`} aria-hidden="true">
      {blobs.map((b, i) => (
        <div
          key={i}
          className={`absolute rounded-full blur-3xl ${b.pos} ${b.size} ${b.color} ${b.cls}`}
        />
      ))}
    </div>
  )
}
