import { useState } from 'react'
import AdminTopbar from '../../components/admin/AdminTopbar'
import { useAdminUi } from '../../components/admin/AdminUiContext'
import PageContainer from '../../components/layout/PageContainer'
import Card from '../../components/ui/Card'
import Button from '../../components/ui/Button'
import { useAdminStore } from '../../store/useAdminStore'

export default function AdminSettingsPage() {
  const { openMobileNav } = useAdminUi()
  const settings = useAdminStore((s) => s.settings)
  const updateSettings = useAdminStore((s) => s.updateSettings)

  const [transferFee, setTransferFee] = useState(String(settings.transferFee))
  const [withdrawalFee, setWithdrawalFee] = useState(String(settings.withdrawalFee))
  const [dailyTransferLimit, setDailyTransferLimit] = useState(String(settings.dailyTransferLimit))
  const [level2DailyLimit, setLevel2DailyLimit] = useState(String(settings.level2DailyLimit))

  function handleSave() {
    updateSettings({
      transferFee: Number(transferFee) || 0,
      withdrawalFee: Number(withdrawalFee) || 0,
      dailyTransferLimit: Number(dailyTransferLimit) || 0,
      level2DailyLimit: Number(level2DailyLimit) || 0,
    })
  }

  return (
    <>
      <AdminTopbar title="Paramètres système" subtitle="Frais, plafonds et disponibilité de la plateforme" onOpenMobileNav={openMobileNav} />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <p className="mb-4 text-base font-semibold text-slate-900">Frais et plafonds</p>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <Field label="Frais de transfert (FCFA)" value={transferFee} onChange={setTransferFee} />
            <Field label="Frais de retrait (FCFA)" value={withdrawalFee} onChange={setWithdrawalFee} />
            <Field label="Plafond journalier transfert (FCFA)" value={dailyTransferLimit} onChange={setDailyTransferLimit} />
            <Field label="Plafond niveau 2 (FCFA)" value={level2DailyLimit} onChange={setLevel2DailyLimit} />
          </div>
          <Button className="mt-5" onClick={handleSave}>
            Enregistrer les paramètres
          </Button>
        </Card>

        <Card className="p-5 sm:p-6">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-base font-semibold text-slate-900">Mode maintenance</p>
              <p className="mt-1 text-sm text-slate-500">
                Bloque temporairement les nouvelles opérations pour les utilisateurs de l'app client.
              </p>
            </div>
            <button
              onClick={() => updateSettings({ maintenanceMode: !settings.maintenanceMode })}
              className={`relative h-6 w-11 shrink-0 rounded-full transition-colors ${
                settings.maintenanceMode ? 'bg-amber-500' : 'bg-slate-200'
              }`}
            >
              <span
                className={`absolute top-0.5 h-5 w-5 rounded-full bg-white shadow transition-transform ${
                  settings.maintenanceMode ? 'translate-x-[22px]' : 'translate-x-0.5'
                }`}
              />
            </button>
          </div>
        </Card>
      </PageContainer>
    </>
  )
}

function Field({ label, value, onChange }: { label: string; value: string; onChange: (v: string) => void }) {
  return (
    <div>
      <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{label}</label>
      <input
        value={value}
        onChange={(e) => onChange(e.target.value.replace(/\D/g, ''))}
        inputMode="numeric"
        className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
      />
    </div>
  )
}
