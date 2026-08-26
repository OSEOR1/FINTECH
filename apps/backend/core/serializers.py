from rest_framework import serializers

from users.models import User

from .models import Contact, CreditPlan, Invoice, KycLevel, Operator, Transaction


class ContactSerializer(serializers.ModelSerializer):
    initials = serializers.CharField(read_only=True)

    class Meta:
        model = Contact
        fields = ['id', 'name', 'phone', 'account_ref', 'initials']


class TransactionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Transaction
        fields = ['id', 'kind', 'label', 'meta', 'amount', 'status', 'ref', 'created_at']
        read_only_fields = fields


class InvoiceSerializer(serializers.ModelSerializer):
    class Meta:
        model = Invoice
        fields = ['id', 'provider', 'category', 'label', 'amount', 'due_date', 'status', 'ref', 'color_key']
        read_only_fields = ['provider', 'category', 'label', 'amount', 'due_date', 'ref', 'color_key']


class CreditPlanSerializer(serializers.ModelSerializer):
    class Meta:
        model = CreditPlan
        fields = ['id', 'label', 'price', 'detail']


class OperatorSerializer(serializers.ModelSerializer):
    plans = CreditPlanSerializer(many=True, read_only=True)

    class Meta:
        model = Operator
        fields = ['id', 'slug', 'name', 'color_key', 'plans']


class KycLevelSerializer(serializers.ModelSerializer):
    status = serializers.SerializerMethodField()

    class Meta:
        model = KycLevel
        fields = ['level', 'title', 'detail', 'status']

    def get_status(self, obj: KycLevel) -> str:
        user: User | None = self.context.get('user')
        if user is None:
            return 'incomplete'
        if obj.level < user.kyc_level:
            return 'verified'
        if obj.level == user.kyc_level:
            return 'active'
        return 'incomplete'
