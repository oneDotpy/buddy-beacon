from django.shortcuts import render, redirect, get_object_or_404
from django.contrib.auth.decorators import login_required
from django.contrib import messages
from django.utils import timezone
from rest_framework import generics, permissions, status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework.views import APIView

from channels.layers import get_channel_layer
from asgiref.sync import async_to_sync

from .models import BuddyRequest, BuddySession, ChatMessage
from .serializers import BuddyRequestSerializer, BuddySessionSerializer, ChatMessageSerializer
from accounts.models import User


# ── Web views ─────────────────────────────────────────────────────────────────

@login_required
def home(request):
    pending_requests = BuddyRequest.objects.filter(
        buddy=request.user, status='pending'
    ).count()
    active_session = BuddySession.objects.filter(
        buddy_request__requester=request.user,
        buddy_request__status='active',
        ended_at__isnull=True,
    ).first() or BuddySession.objects.filter(
        buddy_request__buddy=request.user,
        buddy_request__status='active',
        ended_at__isnull=True,
    ).first()
    return render(request, 'buddies/home.html', {
        'pending_requests': pending_requests,
        'active_session': active_session,
    })


@login_required
def search_results(request):
    destination = request.GET.get('destination', '')
    requested_time = request.GET.get('requested_time', '')
    available_buddies = User.objects.filter(
        is_available_as_buddy=True
    ).exclude(pk=request.user.pk)
    if destination:
        request.session['pending_destination'] = destination
        request.session['pending_time'] = requested_time
    return render(request, 'buddies/results.html', {
        'buddies': available_buddies,
        'destination': destination,
        'requested_time': requested_time,
    })


@login_required
def request_buddy(request, buddy_id):
    buddy = get_object_or_404(User, pk=buddy_id, is_available_as_buddy=True)
    destination = request.session.get('pending_destination', '')
    requested_time_str = request.session.get('pending_time', '')

    if request.method == 'POST':
        destination = request.POST.get('destination', destination)
        requested_time_str = request.POST.get('requested_time', requested_time_str)
        try:
            req_time = timezone.datetime.fromisoformat(requested_time_str)
        except (ValueError, TypeError):
            req_time = timezone.now()
        br = BuddyRequest.objects.create(
            requester=request.user,
            buddy=buddy,
            destination=destination,
            requested_time=req_time,
        )
        messages.success(request, f'Buddy request sent to {buddy.full_name}!')
        return redirect('buddies:view_request', pk=br.pk)

    return render(request, 'buddies/request_buddy.html', {
        'buddy': buddy,
        'destination': destination,
        'requested_time': requested_time_str,
    })


@login_required
def view_request(request, pk):
    br = get_object_or_404(BuddyRequest, pk=pk)
    if request.user not in [br.requester, br.buddy]:
        messages.error(request, 'Access denied.')
        return redirect('buddies:home')
    return render(request, 'buddies/view_request.html', {'buddy_request': br})


@login_required
def respond_to_request(request, pk):
    br = get_object_or_404(BuddyRequest, pk=pk, buddy=request.user, status='pending')
    if request.method == 'POST':
        action = request.POST.get('action')
        if action == 'accept':
            br.status = 'active'
            br.save()
            session = BuddySession.objects.create(buddy_request=br)
            return redirect('buddies:session', pk=session.pk)
        elif action == 'decline':
            br.status = 'declined'
            br.save()
            messages.info(request, 'Request declined.')
            return redirect('buddies:home')
    return redirect('buddies:view_request', pk=pk)


@login_required
def session(request, pk):
    session_obj = get_object_or_404(BuddySession, pk=pk)
    br = session_obj.buddy_request
    if request.user not in [br.requester, br.buddy]:
        messages.error(request, 'Access denied.')
        return redirect('buddies:home')
    other_user = br.buddy if request.user == br.requester else br.requester
    chat_messages = session_obj.messages.select_related('sender').all()
    return render(request, 'buddies/session.html', {
        'session': session_obj,
        'buddy_request': br,
        'other_user': other_user,
        'chat_messages': chat_messages,
    })


@login_required
def end_session(request, pk):
    session_obj = get_object_or_404(BuddySession, pk=pk)
    br = session_obj.buddy_request
    if request.user not in [br.requester, br.buddy]:
        messages.error(request, 'Access denied.')
        return redirect('buddies:home')
    if request.method == 'POST':
        session_obj.ended_at = timezone.now()
        session_obj.save()
        br.status = 'completed'
        br.save()
        return redirect('reviews:rate', session_pk=session_obj.pk)
    return redirect('buddies:session', pk=pk)


@login_required
def incoming_requests(request):
    reqs = BuddyRequest.objects.filter(
        buddy=request.user, status='pending'
    ).select_related('requester').order_by('-created_at')
    return render(request, 'buddies/incoming_requests.html', {'requests': reqs})


@login_required
def report_user(request, session_pk):
    session_obj = get_object_or_404(BuddySession, pk=session_pk)
    if request.method == 'POST':
        messages.warning(request, 'Report submitted. Campus Safety will review it.')
        return redirect('buddies:session', pk=session_pk)
    return render(request, 'buddies/report.html', {'session': session_obj})


# ── API views ─────────────────────────────────────────────────────────────────

class BuddyRequestListCreateAPIView(generics.ListCreateAPIView):
    serializer_class = BuddyRequestSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        return BuddyRequest.objects.filter(
            requester=user
        ).select_related('requester', 'buddy').order_by('-created_at')

    def perform_create(self, serializer):
        br = serializer.save()
        channel_layer = get_channel_layer()
        async_to_sync(channel_layer.group_send)(
            f'user_{br.buddy_id}',
            {
                'type': 'notify',
                'data': {
                    'type': 'buddy_request',
                    'id': br.id,
                    'requester': {
                        'first_name': br.requester.first_name,
                        'last_name': br.requester.last_name,
                    },
                    'destination': br.destination,
                },
            },
        )


class IncomingRequestsAPIView(generics.ListAPIView):
    serializer_class = BuddyRequestSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return BuddyRequest.objects.filter(
            buddy=self.request.user, status='pending'
        ).select_related('requester', 'buddy')


class RespondToRequestAPIView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk):
        br = get_object_or_404(BuddyRequest, pk=pk, buddy=request.user, status='pending')
        action = request.data.get('action')
        if action == 'accept':
            br.status = 'active'
            br.save()
            session = BuddySession.objects.create(buddy_request=br)
            channel_layer = get_channel_layer()
            async_to_sync(channel_layer.group_send)(
                f'user_{br.requester_id}',
                {
                    'type': 'notify',
                    'data': {
                        'type': 'request_accepted',
                        'session_id': session.id,
                        'session': BuddySessionSerializer(session).data,
                    },
                },
            )
            return Response(BuddySessionSerializer(session).data, status=status.HTTP_200_OK)
        elif action == 'decline':
            br.status = 'declined'
            br.save()
            return Response({'status': 'declined'}, status=status.HTTP_200_OK)
        return Response({'error': 'Invalid action.'}, status=status.HTTP_400_BAD_REQUEST)


class SessionDetailAPIView(generics.RetrieveAPIView):
    serializer_class = BuddySessionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        return BuddySession.objects.filter(
            buddy_request__requester=user
        ) | BuddySession.objects.filter(
            buddy_request__buddy=user
        )


class EndSessionAPIView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk):
        session_obj = get_object_or_404(BuddySession, pk=pk)
        br = session_obj.buddy_request
        if request.user not in [br.requester, br.buddy]:
            return Response({'error': 'Access denied.'}, status=status.HTTP_403_FORBIDDEN)
        session_obj.ended_at = timezone.now()
        session_obj.save()
        br.status = 'completed'
        br.save()
        return Response({'status': 'completed'}, status=status.HTTP_200_OK)


class ChatHistoryAPIView(generics.ListAPIView):
    serializer_class = ChatMessageSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        session_pk = self.kwargs['pk']
        session_obj = get_object_or_404(BuddySession, pk=session_pk)
        br = session_obj.buddy_request
        if self.request.user not in [br.requester, br.buddy]:
            return ChatMessage.objects.none()
        return session_obj.messages.select_related('sender').all()
