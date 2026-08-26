from django.contrib import admin
from django.contrib.auth.admin import UserAdmin as DjangoUserAdmin

from .models import User


@admin.register(User)
class UserAdmin(DjangoUserAdmin):
    ordering = ['-date_joined']
    list_display = ['email', 'name', 'phone', 'account_number', 'balance', 'verified', 'is_staff']
    list_filter = ['verified', 'is_staff', 'is_active']
    search_fields = ['email', 'name', 'phone', 'account_number']
    readonly_fields = ['account_number', 'date_joined']

    fieldsets = (
        (None, {'fields': ('email', 'password')}),
        ('Profil', {'fields': ('name', 'phone', 'account_number', 'level_label', 'balance', 'verified', 'language')}),
        ('Sécurité', {'fields': ('pin_enabled', 'two_fa_enabled', 'notifications_enabled')}),
        ('Permissions', {'fields': ('is_active', 'is_staff', 'is_superuser', 'groups', 'user_permissions')}),
        ('Dates', {'fields': ('date_joined',)}),
    )
    add_fieldsets = (
        (None, {
            'classes': ('wide',),
            'fields': ('email', 'name', 'phone', 'password1', 'password2'),
        }),
    )
