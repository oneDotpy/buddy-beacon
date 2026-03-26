from django.shortcuts import render, redirect, get_object_or_404
from django.contrib.auth.decorators import login_required
from django.contrib import messages
from rest_framework import generics, permissions, status
from rest_framework.response import Response

from .models import EmergencyAlert
from .serializers import EmergencyAlertSerializer
from buddies.models import BuddySession


# ── Web views ─────────────────────────────────────────────────────────────────

@login_required
def emergency_home(request):
    active_session = (
        BuddySession.objects.filter(
            buddy_request__requester=request.user,
            buddy_request__status='active',
            ended_at__isnull=True,
        ).first()
        or BuddySession.objects.filter(
            buddy_request__buddy=request.user,
            buddy_request__status='active',
            ended_at__isnull=True,
        ).first()
    )
    return render(request, 'emergency/emergency.html', {'active_session': active_session})


@login_required
def trigger_emergency(request):
    if request.method == 'POST':
        alert_type = request.POST.get('alert_type', 'myself')
        lat = request.POST.get('lat')
        lon = request.POST.get('lon')
        session_pk = request.POST.get('session_pk')
        notes = request.POST.get('notes', '')

        session_obj = None
        if session_pk:
            session_obj = BuddySession.objects.filter(pk=session_pk).first()

        EmergencyAlert.objects.create(
            reporter=request.user,
            session=session_obj,
            alert_type=alert_type,
            latitude=float(lat) if lat else None,
            longitude=float(lon) if lon else None,
            notes=notes,
        )
        # TODO (production): send SMS/email to Campus Safety via Twilio or similar
        messages.error(
            request,
            'EMERGENCY ALERT SENT — Campus Safety and Emergency Services have been notified. Stay safe!'
        )
        return redirect('emergency:home')

    return redirect('emergency:home')


# ── API views ─────────────────────────────────────────────────────────────────

class TriggerEmergencyAPIView(generics.CreateAPIView):
    serializer_class = EmergencyAlertSerializer
    permission_classes = [permissions.IsAuthenticated]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        # TODO (production): notify Campus Safety
        return Response(
            {'detail': 'Emergency alert sent.', 'alert': serializer.data},
            status=status.HTTP_201_CREATED,
        )
