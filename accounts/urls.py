from django.urls import path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from . import views

app_name = 'accounts'

urlpatterns = [
    # Web
    path('', views.landing, name='landing'),
    path('signup/', views.signup, name='signup'),
    path('login/', views.user_login, name='login'),
    path('logout/', views.user_logout, name='logout'),
    path('utorid/', views.utorid_sso, name='utorid_sso'),
    path('profile/', views.profile, name='profile'),
    path('profile/<int:pk>/', views.profile, name='profile_detail'),
    path('profile/edit/', views.profile_edit, name='profile_edit'),

    # API — auth
    path('api/register/', views.RegisterAPIView.as_view(), name='api_register'),
    path('api/token/', TokenObtainPairView.as_view(), name='api_token'),
    path('api/token/refresh/', TokenRefreshView.as_view(), name='api_token_refresh'),

    # API — users
    path('api/me/', views.MeAPIView.as_view(), name='api_me'),
    path('api/users/<int:pk>/', views.PublicProfileAPIView.as_view(), name='api_user_detail'),
    path('api/buddies/available/', views.AvailableBuddiesAPIView.as_view(), name='api_available_buddies'),
]
