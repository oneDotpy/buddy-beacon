from django.shortcuts import render, redirect, get_object_or_404
from django.contrib.auth import login, logout
from django.contrib.auth.decorators import login_required
from django.contrib import messages
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken

from .forms import SignUpForm, LoginForm, ProfileEditForm
from .models import User
from .serializers import RegisterSerializer, UserSerializer, PublicUserSerializer


# ── Web views (browser / HTML) ──────────────────────────────────────────────

def landing(request):
    if request.user.is_authenticated:
        return redirect('buddies:home')
    return render(request, 'accounts/landing.html')


def signup(request):
    if request.user.is_authenticated:
        return redirect('buddies:home')
    form = SignUpForm(request.POST or None)
    if request.method == 'POST' and form.is_valid():
        user = form.save()
        login(request, user)
        return redirect('buddies:home')
    return render(request, 'accounts/signup.html', {'form': form})


def user_login(request):
    if request.user.is_authenticated:
        return redirect('buddies:home')
    form = LoginForm(data=request.POST or None)
    if request.method == 'POST' and form.is_valid():
        login(request, form.get_user())
        return redirect('buddies:home')
    return render(request, 'accounts/login.html', {'form': form})


def user_logout(request):
    logout(request)
    return redirect('accounts:landing')


def utorid_sso(request):
    messages.info(
        request,
        'UTORID SSO requires UofT CAS integration. Please use email login for now.'
    )
    return redirect('accounts:login')


@login_required
def profile(request, pk=None):
    profile_user = get_object_or_404(User, pk=pk) if pk else request.user
    from reviews.models import Review
    reviews = Review.objects.filter(reviewee=profile_user).select_related('reviewer').order_by('-created_at')[:10]
    return render(request, 'accounts/profile.html', {
        'profile_user': profile_user,
        'reviews': reviews,
        'is_own_profile': profile_user == request.user,
    })


@login_required
def profile_edit(request):
    form = ProfileEditForm(request.POST or None, request.FILES or None, instance=request.user)
    if request.method == 'POST' and form.is_valid():
        form.save()
        messages.success(request, 'Profile updated!')
        return redirect('accounts:profile')
    return render(request, 'accounts/profile_edit.html', {'form': form})


# ── API views (Flutter / mobile) ─────────────────────────────────────────────

class RegisterAPIView(generics.CreateAPIView):
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        refresh = RefreshToken.for_user(user)
        return Response({
            'user': UserSerializer(user).data,
            'access': str(refresh.access_token),
            'refresh': str(refresh),
        }, status=status.HTTP_201_CREATED)


class MeAPIView(generics.RetrieveUpdateAPIView):
    serializer_class = UserSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        return self.request.user


class PublicProfileAPIView(generics.RetrieveAPIView):
    serializer_class = PublicUserSerializer
    permission_classes = [permissions.IsAuthenticated]
    queryset = User.objects.all()


class AvailableBuddiesAPIView(generics.ListAPIView):
    serializer_class = PublicUserSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return User.objects.filter(
            is_available_as_buddy=True
        ).exclude(pk=self.request.user.pk)
