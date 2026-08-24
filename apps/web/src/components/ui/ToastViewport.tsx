import { useAppStore } from '../../store/useAppStore'
import ToastList from './ToastList'

export default function ToastViewport() {
  const toasts = useAppStore((s) => s.toasts)
  const dismissToast = useAppStore((s) => s.dismissToast)
  return <ToastList toasts={toasts} onDismiss={dismissToast} />
}
