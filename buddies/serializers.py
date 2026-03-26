from rest_framework import serializers
from django.utils import timezone
from .models import BuddyRequest, BuddySession, ChatMessage
from accounts.serializers import PublicUserSerializer


class BuddyRequestSerializer(serializers.ModelSerializer):
    requester = PublicUserSerializer(read_only=True)
    buddy = PublicUserSerializer(read_only=True)
    buddy_id = serializers.PrimaryKeyRelatedField(
        source='buddy', queryset=__import__('accounts').models.User.objects.all(),
        write_only=True, required=False, allow_null=True,
    )

    class Meta:
        model = BuddyRequest
        fields = (
            'id', 'requester', 'buddy', 'buddy_id',
            'destination', 'requested_time', 'status',
            'created_at', 'updated_at',
        )
        read_only_fields = ('id', 'requester', 'status', 'created_at', 'updated_at')

    def create(self, validated_data):
        validated_data['requester'] = self.context['request'].user
        if 'requested_time' not in validated_data:
            validated_data['requested_time'] = timezone.now()
        return super().create(validated_data)


class ChatMessageSerializer(serializers.ModelSerializer):
    sender_name = serializers.CharField(source='sender.first_name', read_only=True)
    sender_id = serializers.IntegerField(source='sender.id', read_only=True)

    class Meta:
        model = ChatMessage
        fields = ('id', 'sender_id', 'sender_name', 'message', 'timestamp')
        read_only_fields = ('id', 'sender_id', 'sender_name', 'timestamp')


class BuddySessionSerializer(serializers.ModelSerializer):
    buddy_request = BuddyRequestSerializer(read_only=True)
    messages = ChatMessageSerializer(many=True, read_only=True)

    class Meta:
        model = BuddySession
        fields = (
            'id', 'buddy_request',
            'requester_lat', 'requester_lon',
            'buddy_lat', 'buddy_lon',
            'started_at', 'ended_at',
            'messages',
        )
        read_only_fields = ('id', 'buddy_request', 'started_at')
