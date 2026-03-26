from channels.middleware import BaseMiddleware
from channels.db import database_sync_to_async
from django.contrib.auth.models import AnonymousUser


class JWTAuthMiddleware(BaseMiddleware):
    """Authenticates WebSocket connections via ?token=<access_token> query param."""

    async def __call__(self, scope, receive, send):
        token = self._extract_token(scope)
        scope['user'] = await self._get_user(token) if token else AnonymousUser()
        return await super().__call__(scope, receive, send)

    @staticmethod
    def _extract_token(scope):
        qs = scope.get('query_string', b'').decode()
        for part in qs.split('&'):
            if part.startswith('token='):
                return part[6:]
        return None

    @database_sync_to_async
    def _get_user(self, token):
        from rest_framework_simplejwt.tokens import AccessToken
        from django.contrib.auth import get_user_model
        try:
            payload = AccessToken(token)
            return get_user_model().objects.get(id=payload['user_id'])
        except Exception:
            return AnonymousUser()
