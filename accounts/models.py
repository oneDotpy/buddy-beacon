from django.contrib.auth.models import AbstractUser, BaseUserManager
from django.db import models
from django.core.validators import RegexValidator
from django.db.models import Avg

UOFT_EMAIL_VALIDATOR = RegexValidator(
    regex=r'^[a-zA-Z0-9._%+\-]+@(mail\.utoronto\.ca|utoronto\.ca|alumni\.utoronto\.ca)$',
    message='Only UofT email addresses are allowed (@mail.utoronto.ca, @utoronto.ca)',
)

YEAR_CHOICES = [
    (1, '1st Year'),
    (2, '2nd Year'),
    (3, '3rd Year'),
    (4, '4th Year'),
    (5, '5th Year+'),
    (6, 'Graduate'),
]


class UserManager(BaseUserManager):
    def create_user(self, email, password=None, **extra_fields):
        if not email:
            raise ValueError('Email is required')
        email = self.normalize_email(email)
        user = self.model(email=email, **extra_fields)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def create_superuser(self, email, password=None, **extra_fields):
        extra_fields.setdefault('is_staff', True)
        extra_fields.setdefault('is_superuser', True)
        return self.create_user(email, password, **extra_fields)


class User(AbstractUser):
    username = None
    email = models.EmailField(unique=True, validators=[UOFT_EMAIL_VALIDATOR])
    first_name = models.CharField(max_length=50)
    last_name = models.CharField(max_length=50)
    program = models.CharField(max_length=100, blank=True)
    year_of_study = models.IntegerField(choices=YEAR_CHOICES, null=True, blank=True)
    age = models.PositiveIntegerField(null=True, blank=True)
    profile_picture = models.ImageField(upload_to='profiles/', blank=True, null=True)
    is_available_as_buddy = models.BooleanField(default=False)
    bio = models.TextField(blank=True, max_length=300)

    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['first_name', 'last_name']

    objects = UserManager()

    def __str__(self):
        return f'{self.first_name} {self.last_name}'

    @property
    def full_name(self):
        return f'{self.first_name} {self.last_name}'

    @property
    def average_rating(self):
        from reviews.models import Review
        avg = Review.objects.filter(reviewee=self).aggregate(Avg('overall_rating'))
        return round(avg['overall_rating__avg'] or 0, 1)

    @property
    def review_count(self):
        from reviews.models import Review
        return Review.objects.filter(reviewee=self).count()
