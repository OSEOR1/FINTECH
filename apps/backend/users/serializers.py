from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from .models import User


class UserSerializer(serializers.ModelSerializer):
    initials = serializers.CharField(read_only=True)

    class Meta:
        model = User
        fields = [
            'id',
            'name',
            'initials',
            'email',
            'phone',
            'account_number',
            'level_label',
            'kyc_level',
            'balance',
            'verified',
            'pin_enabled',
            'two_fa_enabled',
            'notifications_enabled',
            'language',
        ]
        read_only_fields = ['account_number', 'level_label', 'kyc_level', 'balance', 'verified']


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = User
        fields = ['name', 'email', 'phone', 'password']

    def validate_password(self, value: str) -> str:
        validate_password(value)
        return value

    def create(self, validated_data):
        return User.objects.create_user(**validated_data)


class UpdateProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['name', 'email', 'phone', 'language']

    def update(self, instance, validated_data):
        return super().update(instance, validated_data)
