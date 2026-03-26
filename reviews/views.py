from django.shortcuts import render, redirect, get_object_or_404
from django.contrib.auth.decorators import login_required
from django.contrib import messages
from rest_framework import generics, permissions

from .models import Review
from .serializers import ReviewSerializer, CreateReviewSerializer
from buddies.models import BuddySession


# ── Web views ─────────────────────────────────────────────────────────────────

@login_required
def rate_buddy(request, session_pk):
    session_obj = get_object_or_404(BuddySession, pk=session_pk)
    br = session_obj.buddy_request

    if request.user not in [br.requester, br.buddy]:
        messages.error(request, 'Access denied.')
        return redirect('buddies:home')

    other_user = br.buddy if request.user == br.requester else br.requester

    if Review.objects.filter(reviewer=request.user, session=session_obj).exists():
        messages.info(request, 'You have already reviewed this session.')
        return redirect('buddies:home')

    if request.method == 'POST':
        try:
            Review.objects.create(
                reviewer=request.user,
                reviewee=other_user,
                session=session_obj,
                overall_rating=int(request.POST.get('overall_rating', 5)),
                friendliness_rating=int(request.POST.get('friendliness_rating', 5)),
                helpfulness_rating=int(request.POST.get('helpfulness_rating', 5)),
                written_review=request.POST.get('written_review', ''),
            )
            messages.success(request, 'Thank you for your review!')
        except Exception:
            messages.error(request, 'Error submitting review. Please try again.')
        return redirect('buddies:home')

    return render(request, 'reviews/rate.html', {
        'session': session_obj,
        'other_user': other_user,
    })


# ── API views ─────────────────────────────────────────────────────────────────

class CreateReviewAPIView(generics.CreateAPIView):
    serializer_class = CreateReviewSerializer
    permission_classes = [permissions.IsAuthenticated]


class UserReviewsAPIView(generics.ListAPIView):
    serializer_class = ReviewSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user_pk = self.kwargs['user_pk']
        return Review.objects.filter(reviewee_id=user_pk).select_related('reviewer')
