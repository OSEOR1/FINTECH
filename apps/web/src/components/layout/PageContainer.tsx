import type { ReactNode } from 'react'

export default function PageContainer({ children }: { children: ReactNode }) {
  return <div className="space-y-6 px-4 pb-10 sm:px-6 md:px-8">{children}</div>
}
