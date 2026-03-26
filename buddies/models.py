from django.db import models
from django.conf import settings


class BuddyRequest(models.Model):
    STATUS_CHOICES = [
        ('pending', 'Pending'),
        ('accepted', 'Accepted'),
        ('active', 'Active'),
        ('completed', 'Completed'),
        ('cancelled', 'Cancelled'),
        ('declined', 'Declined'),
    ]

    requester = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        related_name='buddy_requests_made',
        on_delete=models.CASCADE,
    )
    buddy = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        related_name='buddy_requests_received',
        on_delete=models.SET_NULL,
        null=True, blank=True,
    )
    destination = models.CharField(max_length=255)
    requested_time = models.DateTimeField()
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='pending')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f'{self.requester} → {self.buddy or "Unmatched"} @ {self.destination}'


class BuddySession(models.Model):
    buddy_request = models.OneToOneField(
        BuddyRequest, on_delete=models.CASCADE, related_name='buddy_session',
    )
    requester_lat = models.FloatField(null=True, blank=True)
    requester_lon = models.FloatField(null=True, blank=True)
    buddy_lat = models.FloatField(null=True, blank=True)
    buddy_lon = models.FloatField(null=True, blank=True)
    started_at = models.DateTimeField(auto_now_add=True)
    ended_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return f'Session #{self.pk} — {self.buddy_request}'


class ChatMessage(models.Model):
    session = models.ForeignKey(
        BuddySession, on_delete=models.CASCADE, related_name='messages',
    )
    sender = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE,
    )
    message = models.TextField()
    timestamp = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['timestamp']

    def __str__(self):
        return f'{self.sender.first_name}: {self.message[:60]}'
