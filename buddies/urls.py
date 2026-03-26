from django.urls import path
from . import views

app_name = 'buddies'

urlpatterns = [
    # Web
    path('', views.home, name='home'),
    path('search/', views.search_results, name='search_results'),
    path('request/<int:buddy_id>/', views.request_buddy, name='request_buddy'),
    path('view-request/<int:pk>/', views.view_request, name='view_request'),
    path('respond/<int:pk>/', views.respond_to_request, name='respond_to_request'),
    path('session/<int:pk>/', views.session, name='session'),
    path('session/<int:pk>/end/', views.end_session, name='end_session'),
    path('incoming/', views.incoming_requests, name='incoming_requests'),
    path('session/<int:session_pk>/report/', views.report_user, name='report_user'),

    # API
    path('api/requests/', views.BuddyRequestListCreateAPIView.as_view(), name='api_requests'),
    path('api/requests/incoming/', views.IncomingRequestsAPIView.as_view(), name='api_incoming'),
    path('api/requests/<int:pk>/respond/', views.RespondToRequestAPIView.as_view(), name='api_respond'),
    path('api/sessions/<int:pk>/', views.SessionDetailAPIView.as_view(), name='api_session'),
    path('api/sessions/<int:pk>/end/', views.EndSessionAPIView.as_view(), name='api_end_session'),
    path('api/sessions/<int:pk>/messages/', views.ChatHistoryAPIView.as_view(), name='api_chat_history'),
]
