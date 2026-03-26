from rest_framework import serializers
from django.contrib.auth.password_validation import validate_password
from .models import User, UOFT_EMAIL_VALIDATOR


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, validators=[validate_password])
    password2 = serializers.CharField(write_only=True)

    class Meta:
        model = User
        fields = ('email', 'first_name', 'last_name', 'password', 'password2')

    def validate_email(self, value):
        UOFT_EMAIL_VALIDATOR(value)
        return value

    def validate(self, data):
        if data['password'] != data['password2']:
            raise serializers.ValidationError({'password': 'Passwords do not match.'})
        return data

    def create(self, validated_data):
        validated_data.pop('password2')
        return User.objects.create_user(**validated_data)


class UserSerializer(serializers.ModelSerializer):
    average_rating = serializers.FloatField(read_only=True)
    review_count = serializers.IntegerField(read_only=True)
    year_of_study_display = serializers.CharField(
        source='get_year_of_study_display', read_only=True
    )

    class Meta:
        model = User
        fields = (
            'id', 'email', 'first_name', 'last_name', 'full_name',
            'program', 'year_of_study', 'year_of_study_display',
            'age', 'bio', 'profile_picture',
            'is_available_as_buddy', 'average_rating', 'review_count',
        )
        read_only_fields = ('id', 'email', 'average_rating', 'review_count')


class PublicUserSerializer(serializers.ModelSerializer):
    """Subset of user fields safe to expose to other users."""
    average_rating = serializers.FloatField(read_only=True)
    review_count = serializers.IntegerField(read_only=True)

    class Meta:
        model = User
        fields = (
            'id', 'first_name', 'last_name', 'full_name',
            'program', 'year_of_study', 'age', 'bio',
            'profile_picture', 'is_available_as_buddy',
            'average_rating', 'review_count',
        )
