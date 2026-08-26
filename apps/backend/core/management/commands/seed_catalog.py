from django.core.management.base import BaseCommand

from core.models import CreditPlan, KycLevel, Operator

OPERATORS = [
    {
        'slug': 'togocel',
        'name': 'Togocel — Crédit & forfaits',
        'color_key': 'indigo',
        'plans': [
            ('Crédit de communication', 1000, 'Crédit direct'),
            ('Crédit de communication', 2000, 'Crédit direct'),
            ('Forfait Internet 5 Go', 3000, 'Valable 30 jours'),
            ('Forfait Internet 10 Go', 5000, 'Valable 30 jours'),
        ],
    },
    {
        'slug': 'moov',
        'name': 'Moov Togo — Crédit & forfaits',
        'color_key': 'amber',
        'plans': [
            ('Crédit de communication', 1000, 'Crédit direct'),
            ('Crédit de communication', 2000, 'Crédit direct'),
            ('Forfait Internet 5 Go', 2800, 'Valable 30 jours'),
            ('Forfait Internet 10 Go', 4800, 'Valable 30 jours'),
        ],
    },
]

KYC_LEVELS = [
    (1, 'Niveau 1 — Basique', 'Numéro de téléphone · Dépôt 50 000 / jour'),
    (2, 'Niveau 2 — Intermédiaire', 'CNI / Passeport · Dépôt 500 000 / jour'),
    (3, 'Niveau 3 — Avancé', 'Justificatif domicile · Plafonds illimités'),
]


class Command(BaseCommand):
    help = 'Seeds the global catalog: telecom operators, credit plans and KYC levels.'

    def handle(self, *args, **options):
        for op_data in OPERATORS:
            operator, _ = Operator.objects.update_or_create(
                slug=op_data['slug'],
                defaults={'name': op_data['name'], 'color_key': op_data['color_key']},
            )
            for label, price, detail in op_data['plans']:
                CreditPlan.objects.update_or_create(
                    operator=operator, label=label, price=price, defaults={'detail': detail}
                )

        for level, title, detail in KYC_LEVELS:
            KycLevel.objects.update_or_create(level=level, defaults={'title': title, 'detail': detail})

        self.stdout.write(self.style.SUCCESS('Catalogue seedé : opérateurs, forfaits et niveaux KYC.'))
