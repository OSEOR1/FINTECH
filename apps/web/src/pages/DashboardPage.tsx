import Topbar from '../components/layout/Topbar'
import PageContainer from '../components/layout/PageContainer'
import BalanceCard from '../components/dashboard/BalanceCard'
import QuickActions from '../components/dashboard/QuickActions'
import RecentTransactions from '../components/dashboard/RecentTransactions'
import StatsPanel from '../components/dashboard/StatsPanel'
import QuickServicesRow from '../components/dashboard/QuickServicesRow'

export default function DashboardPage() {
  return (
    <>
      <Topbar title="Tableau de bord" />
      <PageContainer>
        <BalanceCard />
        <QuickActions />
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-[1fr_360px]">
          <RecentTransactions />
          <StatsPanel />
        </div>
        <QuickServicesRow />
      </PageContainer>
    </>
  )
}
