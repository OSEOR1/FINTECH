import random
from decimal import Decimal, InvalidOperation

from django.db import transaction as db_transaction
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView

from users.serializers import UserSerializer

from .models import Contact, CreditPlan, Invoice, KycLevel, Operator, Transaction
from .serializers import (
    ContactSerializer,
    InvoiceSerializer,
    KycLevelSerializer,
    OperatorSerializer,
    TransactionSerializer,
)

TRANSFER_FEE = Decimal('250')
WITHDRAWAL_FEE = Decimal('100')
DAILY_TRANSFER_LIMIT = Decimal('200000')


def generate_ref(prefix: str) -> str:
    now = timezone.now()
    return f'{prefix}-{now.strftime("%Y%m%d")}-{random.randint(10000, 99999)}'


def parse_amount(raw) -> Decimal | None:
    try:
        amount = Decimal(str(raw))
    except (InvalidOperation, TypeError, ValueError):
        return None
    return amount if amount > 0 else None


class ContactListCreateView(generics.ListCreateAPIView):
    serializer_class = ContactSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Contact.objects.filter(owner=self.request.user)

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)


class TransactionListView(generics.ListAPIView):
    serializer_class = TransactionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Transaction.objects.filter(owner=self.request.user)


class InvoiceListView(generics.ListAPIView):
    serializer_class = InvoiceSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Invoice.objects.filter(owner=self.request.user)


class OperatorListView(generics.ListAPIView):
    queryset = Operator.objects.prefetch_related('plans').all()
    serializer_class = OperatorSerializer
    permission_classes = [permissions.IsAuthenticated]


class KycLevelListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        levels = KycLevel.objects.all()
        data = KycLevelSerializer(levels, many=True, context={'user': request.user}).data
        return Response(data)


class PayInvoiceView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, invoice_id):
        invoice = get_object_or_404(Invoice, id=invoice_id, owner=request.user)
        if invoice.status == Invoice.Status.PAID:
            return Response({'detail': 'Facture déjà payée.'}, status=status.HTTP_400_BAD_REQUEST)
        if request.user.balance < invoice.amount:
            return Response({'detail': 'Solde insuffisant.'}, status=status.HTTP_400_BAD_REQUEST)

        with db_transaction.atomic():
            invoice.status = Invoice.Status.PAID
            invoice.save(update_fields=['status'])
            request.user.balance -= invoice.amount
            request.user.save(update_fields=['balance'])
            ref = generate_ref((invoice.provider[:4] or 'INV').upper())
            tx = Transaction.objects.create(
                owner=request.user,
                kind=Transaction.Kind.BILL,
                label=invoice.label,
                meta="À l'instant",
                amount=-invoice.amount,
                status=Transaction.Status.PAID,
                ref=ref,
            )

        return Response(
            {
                'ref': ref,
                'invoice': InvoiceSerializer(invoice).data,
                'user': UserSerializer(request.user).data,
                'transaction': TransactionSerializer(tx).data,
            }
        )


class BuyPlanView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, plan_id):
        plan = get_object_or_404(CreditPlan.objects.select_related('operator'), id=plan_id)
        if request.user.balance < plan.price:
            return Response({'detail': 'Solde insuffisant.'}, status=status.HTTP_400_BAD_REQUEST)

        with db_transaction.atomic():
            request.user.balance -= plan.price
            request.user.save(update_fields=['balance'])
            ref = generate_ref('CRD')
            tx = Transaction.objects.create(
                owner=request.user,
                kind=Transaction.Kind.CREDIT,
                label=plan.label,
                meta="À l'instant",
                amount=-plan.price,
                status=Transaction.Status.VALIDATED,
                ref=ref,
            )

        return Response(
            {'ref': ref, 'user': UserSerializer(request.user).data, 'transaction': TransactionSerializer(tx).data}
        )


class RechargeView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        method = (request.data.get('method') or '').strip()
        amount = parse_amount(request.data.get('amount'))
        if not method or amount is None:
            return Response({'detail': 'Montant ou méthode invalide.'}, status=status.HTTP_400_BAD_REQUEST)

        with db_transaction.atomic():
            request.user.balance += amount
            request.user.save(update_fields=['balance'])
            ref = generate_ref((method[:3] or 'RCH').upper())
            tx = Transaction.objects.create(
                owner=request.user,
                kind=Transaction.Kind.RECHARGE,
                label=f'Recharge {method}',
                meta="À l'instant",
                amount=amount,
                status=Transaction.Status.VALIDATED,
                ref=ref,
            )

        return Response(
            {'ref': ref, 'user': UserSerializer(request.user).data, 'transaction': TransactionSerializer(tx).data}
        )


class WithdrawView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        method = (request.data.get('method') or '').strip()
        amount = parse_amount(request.data.get('amount'))
        if not method or amount is None:
            return Response({'detail': 'Montant ou méthode invalide.'}, status=status.HTTP_400_BAD_REQUEST)

        total = amount + WITHDRAWAL_FEE
        if request.user.balance < total:
            return Response({'detail': 'Solde insuffisant.'}, status=status.HTTP_400_BAD_REQUEST)

        with db_transaction.atomic():
            request.user.balance -= total
            request.user.save(update_fields=['balance'])
            ref = generate_ref('WDR')
            tx = Transaction.objects.create(
                owner=request.user,
                kind=Transaction.Kind.WITHDRAWAL,
                label=f'Retrait vers {method}',
                meta="À l'instant",
                amount=-amount,
                status=Transaction.Status.VALIDATED,
                ref=ref,
            )

        return Response(
            {
                'ref': ref,
                'total': total,
                'user': UserSerializer(request.user).data,
                'transaction': TransactionSerializer(tx).data,
            }
        )


class TransferView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        phone = (request.data.get('phone') or '').strip()
        name = (request.data.get('name') or '').strip()
        motif = (request.data.get('motif') or '').strip()
        amount = parse_amount(request.data.get('amount'))

        if not phone or amount is None:
            return Response({'detail': 'Destinataire ou montant invalide.'}, status=status.HTTP_400_BAD_REQUEST)
        if amount > DAILY_TRANSFER_LIMIT:
            return Response({'detail': 'Le plafond journalier est dépassé.'}, status=status.HTTP_400_BAD_REQUEST)

        total = amount + TRANSFER_FEE
        if request.user.balance < total:
            return Response({'detail': 'Solde insuffisant.'}, status=status.HTTP_400_BAD_REQUEST)

        with db_transaction.atomic():
            contact, _ = Contact.objects.get_or_create(
                owner=request.user,
                phone=phone,
                defaults={'name': name or phone, 'account_ref': 'Nouveau contact'},
            )
            request.user.balance -= total
            request.user.save(update_fields=['balance'])
            ref = generate_ref('TRF')
            tx = Transaction.objects.create(
                owner=request.user,
                kind=Transaction.Kind.TRANSFER_OUT,
                label=f'Transfert vers {contact.name}',
                meta=motif or "À l'instant",
                amount=-amount,
                status=Transaction.Status.VALIDATED,
                ref=ref,
            )

        return Response(
            {
                'ref': ref,
                'total': total,
                'contact': ContactSerializer(contact).data,
                'user': UserSerializer(request.user).data,
                'transaction': TransactionSerializer(tx).data,
            }
        )
