import { Routes, Route } from 'react-router-dom'
import { RequireAuth, RequireBusiness, RequireGuest } from './auth/RequireAuth'
import LandingPage from './pages/public/LandingPage'
import LoginPage from './pages/public/LoginPage'
import SignupPage from './pages/public/SignupPage'
import AppLayout from './components/layout/AppLayout'
import DashboardPage from './pages/DashboardPage'
import WalletPage from './pages/WalletPage'
import AccountsPage from './pages/AccountsPage'
import TransfersPage from './pages/TransfersPage'
import SendMoneyFlow from './pages/SendMoneyFlow'
import RechargePage from './pages/RechargePage'
import WithdrawPage from './pages/WithdrawPage'
import PaymentsPage from './pages/PaymentsPage'
import CreditPage from './pages/CreditPage'
import InvoicesPage from './pages/InvoicesPage'
import KycPage from './pages/KycPage'
import SettingsPage from './pages/SettingsPage'
import TeamPage from './pages/TeamPage'
import ApiKeysPage from './pages/ApiKeysPage'
import NotFoundPage from './pages/NotFoundPage'
import AdminLayout from './components/admin/AdminLayout'
import AdminOverviewPage from './pages/admin/AdminOverviewPage'
import AdminUsersPage from './pages/admin/AdminUsersPage'
import AdminTransactionsPage from './pages/admin/AdminTransactionsPage'
import AdminKycPage from './pages/admin/AdminKycPage'
import AdminRechargesPage from './pages/admin/AdminRechargesPage'
import AdminInvoicesPage from './pages/admin/AdminInvoicesPage'
import AdminReportsPage from './pages/admin/AdminReportsPage'
import AdminPartnersPage from './pages/admin/AdminPartnersPage'
import AdminSettingsPage from './pages/admin/AdminSettingsPage'
import AdminAuditPage from './pages/admin/AdminAuditPage'

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<LandingPage />} />
      <Route
        path="/connexion"
        element={
          <RequireGuest>
            <LoginPage />
          </RequireGuest>
        }
      />
      <Route
        path="/inscription"
        element={
          <RequireGuest>
            <SignupPage />
          </RequireGuest>
        }
      />

      <Route
        element={
          <RequireAuth>
            <AppLayout />
          </RequireAuth>
        }
      >
        <Route path="/dashboard" element={<DashboardPage />} />
        <Route path="/portefeuille" element={<WalletPage />} />
        <Route path="/comptes" element={<AccountsPage />} />
        <Route path="/transferts" element={<TransfersPage />} />
        <Route path="/transferts/envoyer" element={<SendMoneyFlow />} />
        <Route path="/recharge" element={<RechargePage />} />
        <Route path="/retrait" element={<WithdrawPage />} />
        <Route path="/paiements" element={<PaymentsPage />} />
        <Route path="/credit" element={<CreditPage />} />
        <Route path="/factures" element={<InvoicesPage />} />
        <Route path="/kyc" element={<KycPage />} />
        <Route path="/parametres" element={<SettingsPage />} />
        <Route
          path="/equipe"
          element={
            <RequireBusiness>
              <TeamPage />
            </RequireBusiness>
          }
        />
        <Route
          path="/cles-api"
          element={
            <RequireBusiness>
              <ApiKeysPage />
            </RequireBusiness>
          }
        />
      </Route>

      <Route element={<AdminLayout />}>
        <Route path="/admin" element={<AdminOverviewPage />} />
        <Route path="/admin/utilisateurs" element={<AdminUsersPage />} />
        <Route path="/admin/transactions" element={<AdminTransactionsPage />} />
        <Route path="/admin/kyc" element={<AdminKycPage />} />
        <Route path="/admin/recharges" element={<AdminRechargesPage />} />
        <Route path="/admin/factures" element={<AdminInvoicesPage />} />
        <Route path="/admin/rapports" element={<AdminReportsPage />} />
        <Route path="/admin/partenaires" element={<AdminPartnersPage />} />
        <Route path="/admin/parametres" element={<AdminSettingsPage />} />
        <Route path="/admin/audit" element={<AdminAuditPage />} />
        <Route path="/admin/*" element={<NotFoundPage backTo="/admin" backLabel="Retour à la vue d'ensemble" />} />
      </Route>

      <Route path="*" element={<NotFoundPage backTo="/" backLabel="Retour à l'accueil" />} />
    </Routes>
  )
}
