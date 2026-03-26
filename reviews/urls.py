from django.urls import path
from . import views

app_name = 'reviews'

urlpatterns = [
    # Web
    path('rate/<int:session_pk>/', views.rate_buddy, name='rate'),

    # API
    path('api/reviews/', views.CreateReviewAPIView.as_view(), name='api_create_review'),
    path('api/users/<int:user_pk>/reviews/', views.UserReviewsAPIView.as_view(), name='api_user_reviews'),
]
