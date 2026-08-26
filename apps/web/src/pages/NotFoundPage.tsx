import { useNavigate } from 'react-router-dom'
import { Compass } from 'lucide-react'
import Button from '../components/ui/Button'

interface NotFoundPageProps {
  backTo?: string
  backLabel?: string
}

export default function NotFoundPage({ backTo = '/', backLabel = 'Retour au tableau de bord' }: NotFoundPageProps) {
  const navigate = useNavigate()
  return (
    <div className="flex min-h-screen flex-1 flex-col items-center justify-center gap-4 bg-slate-100 p-8 text-center">
      <div className="flex h-16 w-16 items-center justify-center rounded-full bg-brand-50 text-brand-600">
        <Compass className="h-8 w-8" />
      </div>
      <div>
        <p className="text-xl font-bold text-slate-900">Page introuvable</p>
        <p className="mt-1 text-sm text-slate-500">Cette page n'existe pas ou a été déplacée.</p>
      </div>
      <Button onClick={() => navigate(backTo)}>{backLabel}</Button>
    </div>
  )
}
