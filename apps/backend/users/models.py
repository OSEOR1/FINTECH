import random
import string
from datetime import date

from django.contrib.auth.base_user import AbstractBaseUser, BaseUserManager
from django.contrib.auth.models import PermissionsMixin
from django.db import models


def generate_account_number() -> str:
    year = date.today().year
    suffix = ''.join(random.choices(string.digits, k=6))
    return f'EX-{year}-{suffix}'


class UserManager(BaseUserManager):
    use_in_migrations = True

    def _create_user(self, email: str, password: str | None, **extra_fields):
        if not email:
            raise ValueError('Un email est requis.')
        email = self.normalize_email(email)
        user = self.model(email=email, **extra_fields)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def create_user(self, email: str, password: str | None = None, **extra_fields):
        extra_fields.setdefault('is_staff', False)
        extra_fields.setdefault('is_superuser', False)
        return self._create_user(email, password, **extra_fields)

    def create_superuser(self, email: str, password: str | None = None, **extra_fields):
        extra_fields.setdefault('is_staff', True)
        extra_fields.setdefault('is_superuser', True)
        extra_fields.setdefault('verified', True)
        extra_fields.setdefault('level_label', 'Administrateur')
        if extra_fields.get('is_staff') is not True:
            raise ValueError('Un superutilisateur doit avoir is_staff=True.')
        if extra_fields.get('is_superuser') is not True:
            raise ValueError('Un superutilisateur doit avoir is_superuser=True.')
        return self._create_user(email, password, **extra_fields)


class User(AbstractBaseUser, PermissionsMixin):
    email = models.EmailField(unique=True)
    name = models.CharField(max_length=150)
    phone = models.CharField(max_length=32, unique=True)
    account_number = models.CharField(max_length=32, unique=True, default=generate_account_number, editable=False)

    level_label = models.CharField(max_length=64, default='Niveau basique')
    kyc_level = models.PositiveSmallIntegerField(default=1)
    balance = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    verified = models.BooleanField(default=False)

    pin_enabled = models.BooleanField(default=True)
    two_fa_enabled = models.BooleanField(default=True)
    notifications_enabled = models.BooleanField(default=True)
    language = models.CharField(max_length=16, default='Français')

    is_active = models.BooleanField(default=True)
    is_staff = models.BooleanField(default=False)
    date_joined = models.DateTimeField(auto_now_add=True)

    objects = UserManager()

    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['name', 'phone']

    class Meta:
        ordering = ['-date_joined']

    def __str__(self) -> str:
        return f'{self.name} <{self.email}>'

    @property
    def initials(self) -> str:
        parts = [p for p in self.name.strip().split() if p]
        letters = ''.join(p[0] for p in parts[:2]).upper()
        return letters or '?'
