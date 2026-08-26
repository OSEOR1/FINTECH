from django.urls import path

from .views import (
    BuyPlanView,
    ContactListCreateView,
    InvoiceListView,
    KycLevelListView,
    OperatorListView,
    PayInvoiceView,
    RechargeView,
    TransactionListView,
    TransferView,
    WithdrawView,
)

urlpatterns = [
    path('contacts/', ContactListCreateView.as_view(), name='contacts-list'),
    path('transactions/', TransactionListView.as_view(), name='transactions-list'),
    path('invoices/', InvoiceListView.as_view(), name='invoices-list'),
    path('invoices/<int:invoice_id>/pay/', PayInvoiceView.as_view(), name='invoices-pay'),
    path('operators/', OperatorListView.as_view(), name='operators-list'),
    path('plans/<int:plan_id>/buy/', BuyPlanView.as_view(), name='plans-buy'),
    path('kyc-levels/', KycLevelListView.as_view(), name='kyc-levels-list'),
    path('wallet/recharge/', RechargeView.as_view(), name='wallet-recharge'),
    path('wallet/withdraw/', WithdrawView.as_view(), name='wallet-withdraw'),
    path('wallet/transfer/', TransferView.as_view(), name='wallet-transfer'),
]
