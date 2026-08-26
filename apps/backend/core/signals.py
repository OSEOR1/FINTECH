from django.conf import settings
from django.db.models.signals import post_save
from django.dispatch import receiver

from .models import Contact, Invoice, Transaction
from .views import generate_ref


@receiver(post_save, sender=settings.AUTH_USER_MODEL)
def seed_demo_data_for_new_user(sender, instance, created, **kwargs):
    """Give every freshly registered user a starter wallet + demo activity,
    so their dashboard isn't empty on day one."""
    if not created:
        return

    instance.balance = 25000
    instance.save(update_fields=['balance'])

    Contact.objects.create(owner=instance, name='Koffi Mensah', phone='+228 90 12 34 56', account_ref='EX-2026-001182')
    Contact.objects.create(owner=instance, name='Ama Sena', phone='+228 91 22 45 09', account_ref='EX-2026-003390')

    Transaction.objects.create(
        owner=instance,
        kind=Transaction.Kind.RECHARGE,
        label='Recharge de bienvenue',
        meta="À l'instant",
        amount=25000,
        status=Transaction.Status.VALIDATED,
        ref=generate_ref('WLC'),
    )

    Invoice.objects.create(
        owner=instance,
        provider='CEET',
        category='Électricité',
        label='Facture CEET — exemple',
        amount=12500,
        due_date='30 jours',
        status=Invoice.Status.DUE,
        ref=generate_ref('CEET'),
        color_key='rose',
    )
