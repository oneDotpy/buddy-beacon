from django.urls import path
from . import views

app_name = 'emergency'

urlpatterns = [
    # Web
    path('', views.emergency_home, name='home'),
    path('trigger/', views.trigger_emergency, name='trigger'),

    # API
    path('api/emergency/', views.TriggerEmergencyAPIView.as_view(), name='api_trigger'),
]
