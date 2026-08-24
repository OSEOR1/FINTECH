import { useAdminStore } from '../../store/useAdminStore'
import ToastList from '../ui/ToastList'

export default function AdminToastViewport() {
  const toasts = useAdminStore((s) => s.toasts)
  const dismissToast = useAdminStore((s) => s.dismissToast)
  return <ToastList toasts={toasts} onDismiss={dismissToast} />
}
