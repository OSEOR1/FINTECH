import type { Account } from '../types'

/** Pure derivations over the accounts list — kept out of components so the
 * dashboard, the switcher and the accounts page all agree on what "the
 * active account" or "spendable balance" mean. Mirrors the getters on the
 * mobile app's AppState. */

export function activeAccounts(accounts: Account[]): Account[] {
  return accounts.filter((a) => !a.archived)
}

export function mainAccount(accounts: Account[]): Account | undefined {
  return accounts.find((a) => a.kind === 'main')
}

/** The accounts a user switches *between* — jars are envelopes, not profiles. */
export function switchableAccounts(accounts: Account[]): Account[] {
  return activeAccounts(accounts)
    .filter((a) => a.kind !== 'jar')
    .sort((a, b) => (a.kind === 'main' ? -1 : b.kind === 'main' ? 1 : Number(a.id) - Number(b.id)))
}

export function jarAccounts(accounts: Account[]): Account[] {
  return activeAccounts(accounts).filter((a) => a.kind === 'jar')
}

export function findActiveAccount(accounts: Account[], activeAccountId: string | null): Account | undefined {
  if (activeAccountId) {
    const found = accounts.find((a) => a.id === activeAccountId && !a.archived)
    if (found) return found
  }
  return mainAccount(accounts)
}

/** What the user can spend from right now — the active account's balance,
 * falling back to a total for a session that predates the accounts load. */
export function spendableBalance(
  accounts: Account[],
  activeAccountId: string | null,
  fallbackTotal: number,
): number {
  return findActiveAccount(accounts, activeAccountId)?.balance ?? fallbackTotal
}

export function totalJarBalance(accounts: Account[]): number {
  return jarAccounts(accounts).reduce((sum, j) => sum + j.balance, 0)
}

/** How full a jar is, 0..1. Null when there is no goal to measure against. */
export function jarProgress(jar: Account): number | null {
  if (jar.targetAmount == null || jar.targetAmount <= 0) return null
  return Math.min(1, Math.max(0, jar.balance / jar.targetAmount))
}

export function jarGoalReached(jar: Account): boolean {
  return jar.targetAmount != null && jar.targetAmount > 0 && jar.balance >= jar.targetAmount
}
