from django.db import models
from django.conf import settings
from django.core.validators import MinValueValidator, MaxValueValidator


class Review(models.Model):
    reviewer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        related_name='reviews_given',
        on_delete=models.CASCADE,
    )
    reviewee = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        related_name='reviews_received',
        on_delete=models.CASCADE,
    )
    session = models.ForeignKey(
        'buddies.BuddySession',
        on_delete=models.SET_NULL,
        null=True, blank=True,
        related_name='reviews',
    )
    overall_rating = models.IntegerField(validators=[MinValueValidator(1), MaxValueValidator(5)])
    friendliness_rating = models.IntegerField(validators=[MinValueValidator(1), MaxValueValidator(5)])
    helpfulness_rating = models.IntegerField(validators=[MinValueValidator(1), MaxValueValidator(5)])
    written_review = models.TextField(blank=True, max_length=1000)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']
        unique_together = ('reviewer', 'session')

    def __str__(self):
        return f'{self.reviewer} → {self.reviewee}: {self.overall_rating}/5'
