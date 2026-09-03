import { useState } from 'react'
import { Users, Plus, Trash2 } from 'lucide-react'
import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import Card from '../components/ui/Card'
import Button from '../components/ui/Button'
import Modal from '../components/ui/Modal'
import Avatar from '../components/ui/Avatar'
import { Pill } from '../components/ui/Badge'
import { useAppStore } from '../store/useAppStore'
import { useT } from '../i18n/I18nContext'

const ROLES = ['Administrateur', 'Comptable', 'Caissier'] as const

export default function TeamPage() {
  const t = useT()
  const teamMembers = useAppStore((s) => s.teamMembers)
  const inviteTeamMember = useAppStore((s) => s.inviteTeamMember)
  const removeTeamMember = useAppStore((s) => s.removeTeamMember)

  const [open, setOpen] = useState(false)
  const [name, setName] = useState('')
  const [email, setEmail] = useState('')
  const [role, setRole] = useState<(typeof ROLES)[number]>('Caissier')
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  function resetForm() {
    setName('')
    setEmail('')
    setRole('Caissier')
    setError('')
  }

  async function handleInvite(e: React.FormEvent) {
    e.preventDefault()
    setError('')
    setSubmitting(true)
    try {
      await inviteTeamMember({ name: name.trim(), email: email.trim(), role })
      setOpen(false)
      resetForm()
    } catch {
      setError("Impossible d'envoyer l'invitation. Réessayez.")
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <>
      <Topbar title="Équipe" subtitle="Donnez à vos collaborateurs leur propre accès" />
      <PageContainer>
        <Card className="p-5 sm:p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <Users className="h-5 w-5 text-brand-600" />
              <p className="text-base font-semibold text-slate-900">{t("Membres de l'équipe")} ({teamMembers.length})</p>
            </div>
            <Button onClick={() => setOpen(true)} className="!px-3.5 !py-2 text-xs" icon={<Plus className="h-4 w-4" />}>
              {t('Inviter')}
            </Button>
          </div>

          {teamMembers.length === 0 ? (
            <p className="py-10 text-center text-sm text-slate-400">
              {t('Aucun collaborateur pour le moment. Invitez votre équipe à rejoindre le compte.')}
            </p>
          ) : (
            <div className="divide-y divide-slate-100">
              {teamMembers.map((member) => (
                <div key={member.id} className="flex items-center justify-between gap-3 py-3.5">
                  <div className="flex min-w-0 items-center gap-3">
                    <Avatar initials={member.initials} tone="brand" />
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium text-slate-800">{member.name}</p>
                      <p className="truncate text-xs text-slate-400">{member.email}</p>
                    </div>
                  </div>
                  <div className="flex shrink-0 items-center gap-2">
                    <Pill tone="slate">{t(member.role)}</Pill>
                    <Pill tone={member.status === 'active' ? 'emerald' : 'amber'}>
                      {member.status === 'active' ? t('Actif') : t('Invité')}
                    </Pill>
                    <button
                      onClick={() => removeTeamMember(member.id)}
                      className="rounded-lg p-2 text-slate-400 hover:bg-rose-50 hover:text-rose-600"
                      aria-label={t("Retirer de l'équipe")}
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
        open={open}
        onClose={() => {
          setOpen(false)
          resetForm()
        }}
        title="Inviter un collaborateur"
      >
        <form onSubmit={handleInvite} className="space-y-4">
          {error && <div className="rounded-xl bg-rose-50 px-3.5 py-2.5 text-sm font-medium text-rose-600">{t(error)}</div>}
          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Nom')}</label>
            <input
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="ex. Koffi Mensah"
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
          </div>
          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Email')}</label>
            <input
              required
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="collegue@entreprise.com"
              className="w-full rounded-xl border border-slate-200 px-3.5 py-2.5 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-100"
            />
          </div>
          <div>
            <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-500">{t('Rôle')}</label>
            <div className="flex gap-2">
              {ROLES.map((r) => (
                <button
                  type="button"
                  key={r}
                  onClick={() => setRole(r)}
                  className={`flex-1 rounded-xl border px-3 py-2 text-xs font-semibold transition-colors ${
                    role === r ? 'border-brand-600 bg-brand-50 text-brand-700' : 'border-slate-200 text-slate-500 hover:bg-slate-50'
                  }`}
                >
                  {t(r)}
                </button>
              ))}
            </div>
          </div>
          <Button type="submit" fullWidth disabled={submitting}>
            {submitting ? t('Envoi...') : t("Envoyer l'invitation")}
          </Button>
        </form>
      </Modal>
    </>
  )
}
