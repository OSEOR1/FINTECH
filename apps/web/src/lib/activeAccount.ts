/**
 * The account every money-moving request acts on.
 *
 * Kept as a module-level value (not just in the Zustand store) so the plain
 * `authorizedRequest` helper can read it without importing the store and
 * creating a cycle. The store is the writer; this is the read side that the
 * HTTP layer attaches as the `X-Account-Id` header — exactly what the mobile
 * client does. `null` means "the main account", which is the backend's
 * default when the header is absent.
 */

const STORAGE_KEY = 'ee_active_account_id'

let activeAccountId: string | null = readInitial()

function readInitial(): string | null {
  try {
    return localStorage.getItem(STORAGE_KEY)
  } catch {
    return null
  }
}

export function getActiveAccountId(): string | null {
  return activeAccountId
}

export function setActiveAccountId(id: string | null): void {
  activeAccountId = id
  try {
    if (id) localStorage.setItem(STORAGE_KEY, id)
    else localStorage.removeItem(STORAGE_KEY)
  } catch {
    // A private window or blocked storage — the in-memory value still works
    // for the session, it just won't survive a reload.
  }
}
