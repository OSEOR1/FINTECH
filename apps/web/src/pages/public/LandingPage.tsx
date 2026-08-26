import PublicNav from './components/PublicNav'
import PublicFooter from './components/PublicFooter'
import Hero from './landing/Hero'
import TrustStats from './landing/TrustStats'
import Features from './landing/Features'
import Partners from './landing/Partners'
import PricingTeaser from './landing/PricingTeaser'
import SecurityBand from './landing/SecurityBand'
import ClosingCta from './landing/ClosingCta'

export default function LandingPage() {
  return (
    <div className="min-h-screen bg-white">
      <PublicNav />
      <Hero />
      <TrustStats />
      <Features />
      <Partners />
      <PricingTeaser />
      <SecurityBand />
      <ClosingCta />
      <PublicFooter />
    </div>
  )
}
