import { useNavigate } from 'react-router-dom'
import { quickServices } from '../../data/mockData'
import { useT } from '../../i18n/I18nContext'
import Card from '../ui/Card'

export default function QuickServicesRow() {
  const navigate = useNavigate()
  const t = useT()
  return (
    <Card className="p-5 sm:p-6">
      <div className="mb-4 flex items-center justify-between">
        <p className="text-base font-semibold text-slate-900">{t('Services rapides')}</p>
        <button onClick={() => navigate('/credit')} className="text-sm font-medium text-brand-600 hover:text-brand-700">
          {t('Tous les services')}
        </button>
      </div>
      <div className="grid grid-cols-2 gap-4 sm:grid-cols-4">
        {quickServices.map((service) => (
          <button
            key={service.id}
            onClick={() => navigate(service.id === 'ceet' ? '/factures' : '/recharge', { state: { service: service.name } })}
            className="flex flex-col items-center gap-2 rounded-xl p-3 text-center transition-colors hover:bg-slate-50"
          >
            <div className={`flex h-14 w-14 items-center justify-center rounded-2xl ${service.color} ${service.textColor} text-xs font-bold`}>
              {service.code}
            </div>
            <span className="text-xs font-medium text-slate-600">{service.name}</span>
          </button>
        ))}
      </div>
    </Card>
  )
}
