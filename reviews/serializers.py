from rest_framework import serializers
from .models import Review


class ReviewSerializer(serializers.ModelSerializer):
    reviewer_name = serializers.CharField(source='reviewer.full_name', read_only=True)

    class Meta:
        model = Review
        fields = (
            'id', 'reviewer_name',
            'overall_rating', 'friendliness_rating', 'helpfulness_rating',
            'written_review', 'created_at',
        )
        read_only_fields = ('id', 'reviewer_name', 'created_at')


class CreateReviewSerializer(serializers.ModelSerializer):
    class Meta:
        model = Review
        fields = (
            'session', 'overall_rating', 'friendliness_rating',
            'helpfulness_rating', 'written_review',
        )

    def validate(self, data):
        session = data['session']
        reviewer = self.context['request'].user
        br = session.buddy_request
        if reviewer not in [br.requester, br.buddy]:
            raise serializers.ValidationError('You are not part of this session.')
        if Review.objects.filter(reviewer=reviewer, session=session).exists():
            raise serializers.ValidationError('You have already reviewed this session.')
        data['reviewee'] = br.buddy if reviewer == br.requester else br.requester
        return data

    def create(self, validated_data):
        validated_data['reviewer'] = self.context['request'].user
        return super().create(validated_data)
