from django.contrib import admin
from .models import BuddyRequest, BuddySession, ChatMessage


@admin.register(BuddyRequest)
class BuddyRequestAdmin(admin.ModelAdmin):
    list_display = ('requester', 'buddy', 'destination', 'status', 'requested_time', 'created_at')
    list_filter = ('status',)
    search_fields = ('requester__email', 'buddy__email', 'destination')


@admin.register(BuddySession)
class BuddySessionAdmin(admin.ModelAdmin):
    list_display = ('pk', 'buddy_request', 'started_at', 'ended_at')
    list_filter = ('ended_at',)


@admin.register(ChatMessage)
class ChatMessageAdmin(admin.ModelAdmin):
    list_display = ('sender', 'session', 'message', 'timestamp')
    list_filter = ('timestamp',)
