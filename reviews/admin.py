from django.contrib import admin
from .models import Review


@admin.register(Review)
class ReviewAdmin(admin.ModelAdmin):
    list_display = ('reviewer', 'reviewee', 'overall_rating', 'friendliness_rating', 'helpfulness_rating', 'created_at')
    list_filter = ('overall_rating',)
    search_fields = ('reviewer__email', 'reviewee__email')
