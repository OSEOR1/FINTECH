import { useState } from 'react'
import { KeyRound, Plus, Trash2, Copy, Check, AlertTriangle } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Modal from '../components/ui/Modal'
import { Pill } from '../components/ui/Badge'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'
import type { NewApiKey } from '../types'

export default function ApiKeysPage() {
  const t = useT()
  const apiKeys = useAppStore((s) => s.apiKeys)
  const generateApiKey = useAppStore((s) => s.generateApiKey)
  const revokeApiKey = useAppStore((s) => s.revokeApiKey)

  const [createOpen, setCreateOpen] = useState(false)
  const [label, setLabel] = useState('')
  const [submitting, setSubmitting] = useState(false)
  const [revealed, setRevealed] = useState<NewApiKey | null>(null)
  const [copied, setCopied] = useState(false)

  async function handleCreate(e: React.FormEvent) {
    e.preventDefault()
    setSubmitting(true)
    try {
      const key = await generateApiKey(label.trim() || 'Clé sans nom')
      setCreateOpen(false)
      setLabel('')
      setRevealed(key)
      setCopied(false)
    } finally {
      setSubmitting(false)
    }
  }

  async function copyValue() {
    if (!revealed) return
    try {
      await navigator.clipboard.writeText(revealed.value)
      setCopied(true)
      setTimeout(() => setCopied(false), 2000)
    } catch {
      // clipboard API unavailable — the value stays visible for a manual copy
    }
  }

  return (
    <>
      <Topbar title="Clés API" subtitle="Connectez easyExchange à votre caisse ou votre site" />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <KeyRound className="h-5 w-5 text-brand-600" />
              <p className="text-base font-semibold text-slate-900">{t('Vos clés')} ({apiKeys.length})</p>
            </div>
            <Button onClick={() => setCreateOpen(true)} className="!px-3.5 !py-2 text-xs" icon={<Plus className="h-4 w-4" />}>
              {t('Générer une clé')}
            </Button>
          </div>

          {apiKeys.length === 0 ? (
            <p className="py-10 text-center text-sm text-slate-400">
              {t('Aucune clé pour le moment. Générez-en une pour intégrer easyExchange à votre système.')}
            </p>
          ) : (
            <div className="divide-y divide-slate-100">
              {apiKeys.map((key) => (
                <div key={key.id} className="flex items-center justify-between gap-3 py-3.5">
                  <div className="min-w-0">
                    <p className="truncate text-sm font-medium text-slate-800">{key.label}</p>
                    <p className="truncate font-mono text-xs text-slate-400">{key.masked}</p>
                  </div>
                  <div className="flex shrink-0 items-center gap-2">
                    <Pill tone={key.active ? 'emerald' : 'slate'}>{key.active ? t('Active') : t('Révoquée')}</Pill>
                    <button
                      onClick={() => revokeApiKey(key.id)}
                      className="rounded-lg p-2 text-slate-400 hover:bg-rose-50 hover:text-rose-600"
                      aria-label={t('Révoquer')}
                    >
                      <Trash2 className="h-4 w-4" />
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </Card>
      </PageContainer>

      <Modal
        open={createOpen}
        onClose={() => {
          setCreateOpen(false)
          setLabel('')
        }}
        title="Générer une clé API"
      >
        <form onSubmit={handleCreate} className="space-y-4">
          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Nom de la clé')}</label>
            <input
              required
              value={label}
              onChange={(e) => setLabel(e.target.value)}
              placeholder="ex. Caisse boutique Lomé"
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
          </div>
          <Button type="submit" fullWidth disabled={submitting}>
            {submitting ? t('Génération...') : t('Générer')}
          </Button>
        </form>
      </Modal>

      <Modal open={!!revealed} onClose={() => setRevealed(null)} title="Votre nouvelle clé API">
        {revealed && (
          <div className="space-y-4">
            <div className="flex items-start gap-2 rounded-xl bg-amber-50 px-3.5 py-2.5 text-xs font-medium text-amber-700">
              <AlertTriangle className="h-4 w-4 shrink-0" />
              {t('Copiez cette clé maintenant : elle ne sera plus jamais affichée en entier.')}
            </div>
            <div className="flex items-center gap-2 rounded-xl border border-slate-200 bg-slate-50 px-3.5 py-2.5">
              <code className="flex-1 overflow-x-auto whitespace-nowrap font-mono text-xs text-slate-700">{revealed.value}</code>
              <button
                onClick={copyValue}
                className="flex shrink-0 items-center gap-1 rounded-lg bg-white px-2.5 py-1.5 text-xs font-semibold text-slate-600 shadow-sm hover:text-brand-700"
              >
                {copied ? <Check className="h-3.5 w-3.5 text-emerald-600" /> : <Copy className="h-3.5 w-3.5" />}
                {copied ? t('Copié') : t('Copier')}
              </button>
            </div>
            <Button fullWidth onClick={() => setRevealed(null)}>
              {t("J'ai copié ma clé")}
            </Button>
          </div>
        )}
      </Modal>
    </>
  )
}
