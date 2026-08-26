from django.conf import settings
from django.db import models


class Contact(models.Model):
    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='contacts')
    name = models.CharField(max_length=150)
    phone = models.CharField(max_length=32)
    account_ref = models.CharField(max_length=64, blank=True)

    class Meta:
        ordering = ['name']
        constraints = [
            models.UniqueConstraint(fields=['owner', 'phone'], name='unique_contact_per_owner'),
        ]

    def __str__(self) -> str:
        return f'{self.name} ({self.phone})'

    @property
    def initials(self) -> str:
        parts = [p for p in self.name.strip().split() if p]
        letters = ''.join(p[0] for p in parts[:2]).upper()
        return letters or '?'


class Transaction(models.Model):
    class Kind(models.TextChoices):
        RECHARGE = 'recharge', 'Recharge'
        TRANSFER_OUT = 'transfer_out', 'Transfert envoyé'
        TRANSFER_IN = 'transfer_in', 'Transfert reçu'
        BILL = 'bill', 'Facture'
        WITHDRAWAL = 'withdrawal', 'Retrait'
        CREDIT = 'credit', 'Crédit & forfait'

    class Status(models.TextChoices):
        VALIDATED = 'valide', 'Validé'
        PENDING = 'en_cours', 'En cours'
        SUSPECT = 'suspect', 'Suspect'
        PAID = 'paye', 'Payé'
        FAILED = 'echoue', 'Échoué'

    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='transactions')
    kind = models.CharField(max_length=16, choices=Kind.choices)
    label = models.CharField(max_length=200)
    meta = models.CharField(max_length=200, blank=True)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    status = models.CharField(max_length=16, choices=Status.choices, default=Status.VALIDATED)
    ref = models.CharField(max_length=64, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self) -> str:
        return f'{self.ref} — {self.label}'


class Invoice(models.Model):
    class Status(models.TextChoices):
        DUE = 'due', 'À régler'
        PAID = 'paid', 'Payée'

    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='invoices')
    provider = models.CharField(max_length=100)
    category = models.CharField(max_length=100)
    label = models.CharField(max_length=200)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    due_date = models.CharField(max_length=64)
    status = models.CharField(max_length=8, choices=Status.choices, default=Status.DUE)
    ref = models.CharField(max_length=64, unique=True)
    color_key = models.CharField(max_length=16, default='brand')

    class Meta:
        ordering = ['status', 'due_date']

    def __str__(self) -> str:
        return f'{self.label} ({self.get_status_display()})'


class Operator(models.Model):
    slug = models.SlugField(unique=True)
    name = models.CharField(max_length=100)
    color_key = models.CharField(max_length=16, default='brand')

    class Meta:
        ordering = ['name']

    def __str__(self) -> str:
        return self.name


class CreditPlan(models.Model):
    operator = models.ForeignKey(Operator, on_delete=models.CASCADE, related_name='plans')
    label = models.CharField(max_length=150)
    price = models.DecimalField(max_digits=10, decimal_places=2)
    detail = models.CharField(max_length=150, blank=True)

    class Meta:
        ordering = ['price']

    def __str__(self) -> str:
        return f'{self.operator.name} — {self.label} ({self.price})'


class KycLevel(models.Model):
    level = models.PositiveSmallIntegerField(unique=True)
    title = models.CharField(max_length=150)
    detail = models.CharField(max_length=200)

    class Meta:
        ordering = ['level']

    def __str__(self) -> str:
        return self.title
