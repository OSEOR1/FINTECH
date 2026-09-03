import { createContext, useContext, useMemo, type ReactNode } from 'react'
import { useAppStore } from '../store/useAppStore'
import { en } from './en'

export type Locale = 'fr' | 'en'

export function localeFromLanguage(language: string): Locale {
  return language === 'English' ? 'en' : 'fr'
}

interface I18nContextValue {
  locale: Locale
  /** Looks up `text` (the French source string, used as the dictionary key)
   * in the active language's translations — falls back to the French text
   * itself when the locale is French or no translation exists yet, so a
   * missing entry degrades to "still French" rather than a blank string. */
  t: (text: string) => string
}

const I18nContext = createContext<I18nContextValue>({ locale: 'fr', t: (s) => s })

/** Wraps the authenticated dashboard so every screen can translate its own
 * text via `useT()`, reactively, as soon as the profile's language changes
 * — no page reload required. */
export function I18nProvider({ children }: { children: ReactNode }) {
  const language = useAppStore((s) => s.user.language)

  const value = useMemo<I18nContextValue>(() => {
    const locale = localeFromLanguage(language)
    return {
      locale,
      t: (text: string) => (locale === 'en' ? (en[text] ?? text) : text),
    }
  }, [language])

  return <I18nContext.Provider value={value}>{children}</I18nContext.Provider>
}

export function useT() {
  return useContext(I18nContext).t
}

export function useLocale() {
  return useContext(I18nContext).locale
}
