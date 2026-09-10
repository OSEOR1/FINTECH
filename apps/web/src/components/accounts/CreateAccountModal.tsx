import { useState } from 'react'
import Modal from '../ui/Modal'
import Button from '../ui/Button'
import { isApiError } from '../../auth/AuthContext'
import { useAppStore } from '../../store/useAppStore'
import { useT } from '../../i18n/I18nContext'

interface CreateAccountModalProps {
  open: boolean
  onClose: () => void
  kind: 'sub' | 'jar'
}

/** Creates a sub-account or a jar. One modal for both, because the only real
 * difference is whether a savings goal makes sense — same as the mobile sheet. */
export default function CreateAccountModal({ open, onClose, kind }: CreateAccountModalProps) {
  const t = useT()
  const createAccount = useAppStore((s) => s.createAccount)
  const [label, setLabel] = useState('')
  const [target, setTarget] = useState('')
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  const isJar = kind === 'jar'
  const targetNum = Number(target.replace(/\D/g, '')) || 0

  function handleClose() {
    setLabel('')
    setTarget('')
    setError('')
    setSubmitting(false)
    onClose()
  }

  async function handleSubmit() {
    if (submitting) return
    const trimmed = label.trim()
    if (!trimmed) {
      setError('Le nom est requis.')
      return
    }
    if (trimmed.length > 40) {
      setError('Le nom est trop long.')
      return
    }
    setError('')
    setSubmitting(true)
    try {
      await createAccount({ kind, label: trimmed, targetAmount: isJar && targetNum > 0 ? targetNum : null })
      handleClose()
    } catch (err) {
      setError(isApiError(err) ? err.message : 'Création impossible pour le moment.')
      setSubmitting(false)
    }
  }

  return (
    <Modal open={open} onClose={handleClose} title={isJar ? 'Nouvelle caisse' : 'Nouveau compte secondaire'}>
      <div>
        <p className="mb-4 text-xs text-slate-500">
          {isJar
            ? t("Une caisse met de l'argent de côté à l'intérieur de votre compte. Vous pouvez payer directement depuis une caisse.")
            : t('Un compte secondaire a son propre numéro et son propre historique — pratique pour séparer une activité de vos dépenses personnelles.')}
        </p>

        <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">
          {t(isJar ? 'Nom de la caisse' : 'Nom du compte')}
        </label>
        <input
          value={label}
          onChange={(e) => {
            setLabel(e.target.value)
            setError('')
          }}
          autoFocus
          maxLength={40}
          placeholder={isJar ? 'Loyer, Voyage, Scolarité…' : 'Boutique, Freelance…'}
          className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
        />

        {isJar && (
          <>
            <label className="mb-1.5 mt-3 block text-xs font-semibold uppercase tracking-wide text-slate-500">
              {t('Objectif (facultatif)')}
            </label>
            <div className="relative">
              <input
                value={target}
                onChange={(e) => {
                  setTarget(e.target.value.replace(/\D/g, ''))
                  setError('')
                }}
                inputMode="numeric"
                placeholder="120 000"
                className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 pr-16 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
              />
              <span className="pointer-events-none absolute right-3.5 top-1/2 -translate-y-1/2 text-xs font-medium text-slate-400">
                FCFA
              </span>
            </div>
          </>
        )}

        {error && <p className="mt-2 text-xs font-medium text-rose-500">{t(error)}</p>}

        <Button fullWidth className="mt-5" onClick={handleSubmit} disabled={submitting || !label.trim()}>
          {submitting ? t('Un instant...') : t(isJar ? 'Créer la caisse' : 'Ouvrir le compte')}
        </Button>
      </div>
    </Modal>
  )
}
