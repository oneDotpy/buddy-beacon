from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

urlpatterns = [
    path('admin/', admin.site.urls),
    path('', include('accounts.urls')),
    path('buddies/', include('buddies.urls')),
    path('reviews/', include('reviews.urls')),
    path('emergency/', include('emergency.urls')),
] + static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
