from django.contrib import admin
from .models import EmergencyAlert


@admin.register(EmergencyAlert)
class EmergencyAlertAdmin(admin.ModelAdmin):
    list_display = ('reporter', 'alert_type', 'latitude', 'longitude', 'created_at', 'resolved')
    list_filter = ('alert_type', 'resolved')
    search_fields = ('reporter__email',)
    actions = ['mark_resolved']

    def mark_resolved(self, request, queryset):
        from django.utils import timezone
        queryset.update(resolved=True, resolved_at=timezone.now())
    mark_resolved.short_description = 'Mark selected alerts as resolved'
