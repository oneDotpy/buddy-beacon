from rest_framework import serializers
from .models import EmergencyAlert


class EmergencyAlertSerializer(serializers.ModelSerializer):
    class Meta:
        model = EmergencyAlert
        fields = ('id', 'alert_type', 'session', 'latitude', 'longitude', 'notes', 'created_at')
        read_only_fields = ('id', 'created_at')

    def create(self, validated_data):
        validated_data['reporter'] = self.context['request'].user
        return super().create(validated_data)
