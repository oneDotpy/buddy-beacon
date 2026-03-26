from django import forms
from django.contrib.auth.forms import UserCreationForm, AuthenticationForm
from .models import User, YEAR_CHOICES


class SignUpForm(UserCreationForm):
    email = forms.EmailField(
        widget=forms.EmailInput(attrs={'placeholder': 'UofT Email', 'class': 'form-input'}),
    )
    first_name = forms.CharField(
        max_length=50,
        widget=forms.TextInput(attrs={'placeholder': 'First Name', 'class': 'form-input'}),
    )
    last_name = forms.CharField(
        max_length=50,
        widget=forms.TextInput(attrs={'placeholder': 'Last Name', 'class': 'form-input'}),
    )
    password1 = forms.CharField(
        label='Password',
        widget=forms.PasswordInput(attrs={'placeholder': 'Password', 'class': 'form-input'}),
    )
    password2 = forms.CharField(
        label='Re-enter Password',
        widget=forms.PasswordInput(attrs={'placeholder': 'Re-enter Password', 'class': 'form-input'}),
    )

    class Meta:
        model = User
        fields = ('email', 'first_name', 'last_name', 'password1', 'password2')


class LoginForm(AuthenticationForm):
    username = forms.EmailField(
        widget=forms.EmailInput(attrs={'placeholder': 'UofT Email', 'class': 'form-input'}),
    )
    password = forms.CharField(
        widget=forms.PasswordInput(attrs={'placeholder': 'Password', 'class': 'form-input'}),
    )


class ProfileEditForm(forms.ModelForm):
    year_of_study = forms.ChoiceField(
        choices=[('', 'Year of Study')] + YEAR_CHOICES,
        required=False,
        widget=forms.Select(attrs={'class': 'form-input'}),
    )

    class Meta:
        model = User
        fields = ('first_name', 'last_name', 'program', 'year_of_study', 'age', 'bio',
                  'profile_picture', 'is_available_as_buddy')
        widgets = {
            'first_name': forms.TextInput(attrs={'class': 'form-input', 'placeholder': 'First Name'}),
            'last_name': forms.TextInput(attrs={'class': 'form-input', 'placeholder': 'Last Name'}),
            'program': forms.TextInput(attrs={'class': 'form-input', 'placeholder': 'Program (e.g. Computer Science)'}),
            'age': forms.NumberInput(attrs={'class': 'form-input', 'placeholder': 'Age', 'min': 16, 'max': 99}),
            'bio': forms.Textarea(attrs={'class': 'form-input', 'placeholder': 'Short bio...', 'rows': 3}),
        }
