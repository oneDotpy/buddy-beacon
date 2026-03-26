from django.db import models
from django.conf import settings


class EmergencyAlert(models.Model):
    ALERT_TYPE_CHOICES = [
        ('myself', 'For Myself'),
        ('buddy', 'For My Buddy'),
    ]

    reporter = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='emergency_alerts',
    )
    session = models.ForeignKey(
        'buddies.BuddySession',
        on_delete=models.SET_NULL,
        null=True, blank=True,
        related_name='emergency_alerts',
    )
    alert_type = models.CharField(max_length=10, choices=ALERT_TYPE_CHOICES)
    latitude = models.FloatField(null=True, blank=True)
    longitude = models.FloatField(null=True, blank=True)
    notes = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    resolved = models.BooleanField(default=False)
    resolved_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f'EMERGENCY — {self.reporter} ({self.get_alert_type_display()}) at {self.created_at:%Y-%m-%d %H:%M}'
