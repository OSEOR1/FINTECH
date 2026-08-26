from django.contrib import admin

from .models import Contact, CreditPlan, Invoice, KycLevel, Operator, Transaction


@admin.register(Contact)
class ContactAdmin(admin.ModelAdmin):
    list_display = ['name', 'phone', 'owner', 'account_ref']
    search_fields = ['name', 'phone', 'owner__email']


@admin.register(Transaction)
class TransactionAdmin(admin.ModelAdmin):
    list_display = ['ref', 'owner', 'kind', 'label', 'amount', 'status', 'created_at']
    list_filter = ['kind', 'status']
    search_fields = ['ref', 'label', 'owner__email']


@admin.register(Invoice)
class InvoiceAdmin(admin.ModelAdmin):
    list_display = ['ref', 'owner', 'provider', 'label', 'amount', 'status', 'due_date']
    list_filter = ['status', 'provider']
    search_fields = ['ref', 'label', 'owner__email']


class CreditPlanInline(admin.TabularInline):
    model = CreditPlan
    extra = 1


@admin.register(Operator)
class OperatorAdmin(admin.ModelAdmin):
    list_display = ['name', 'slug', 'color_key']
    inlines = [CreditPlanInline]


@admin.register(KycLevel)
class KycLevelAdmin(admin.ModelAdmin):
    list_display = ['level', 'title', 'detail']
