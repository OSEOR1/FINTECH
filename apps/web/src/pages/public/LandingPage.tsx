import { useState } from 'react'
import PublicNav from './components/PublicNav'
import PublicFooter from './components/PublicFooter'
import Hero from './landing/Hero'
import TrustStats from './landing/TrustStats'
import Features from './landing/Features'
import BusinessSection from './landing/BusinessSection'
import AppShowcase from './landing/AppShowcase'
import Partners from './landing/Partners'
import PricingTeaser from './landing/PricingTeaser'
import SecurityBand from './landing/SecurityBand'
import ClosingCta from './landing/ClosingCta'
import type { LandingMode } from './landing/types'

export default function LandingPage() {
  const [mode, setMode] = useState<LandingMode>('personal')

  return (
    <div className="min-h-screen bg-white">
      <PublicNav mode={mode} onModeChange={setMode} overlay />
      <Hero mode={mode} />
      <TrustStats />
      <Features />
      <BusinessSection />
      <AppShowcase />
      <Partners />
      <PricingTeaser />
      <SecurityBand />
      <ClosingCta mode={mode} />
      <PublicFooter />
    </div>
  )
}
