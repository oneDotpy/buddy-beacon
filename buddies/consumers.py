import json
from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async


class LocationConsumer(AsyncWebsocketConsumer):
    """Broadcasts real-time location updates between requester and buddy."""

    async def connect(self):
        self.session_id = self.scope['url_route']['kwargs']['session_id']
        self.group_name = f'location_{self.session_id}'
        user = self.scope['user']

        if not user.is_authenticated:
            await self.close()
            return

        if not await self.user_in_session(user):
            await self.close()
            return

        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

    async def disconnect(self, close_code):
        await self.channel_layer.group_discard(self.group_name, self.channel_name)

    async def receive(self, text_data):
        try:
            data = json.loads(text_data)
        except json.JSONDecodeError:
            return

        if data.get('type') == 'location_update':
            lat, lon = data.get('lat'), data.get('lon')
            if lat is not None and lon is not None:
                await self.persist_location(lat, lon)
                await self.channel_layer.group_send(self.group_name, {
                    'type': 'location_message',
                    'user_id': self.scope['user'].id,
                    'lat': lat,
                    'lon': lon,
                })

    async def location_message(self, event):
        await self.send(text_data=json.dumps({
            'type': 'location_update',
            'user_id': event['user_id'],
            'lat': event['lat'],
            'lon': event['lon'],
        }))

    @database_sync_to_async
    def user_in_session(self, user):
        from .models import BuddySession
        return BuddySession.objects.filter(
            pk=self.session_id
        ).filter(
            buddy_request__requester=user
        ).exists() or BuddySession.objects.filter(
            pk=self.session_id
        ).filter(
            buddy_request__buddy=user
        ).exists()

    @database_sync_to_async
    def persist_location(self, lat, lon):
        from .models import BuddySession
        try:
            session = BuddySession.objects.select_related(
                'buddy_request__requester', 'buddy_request__buddy'
            ).get(pk=self.session_id)
            user = self.scope['user']
            if user == session.buddy_request.requester:
                session.requester_lat, session.requester_lon = lat, lon
            else:
                session.buddy_lat, session.buddy_lon = lat, lon
            session.save(update_fields=['requester_lat', 'requester_lon', 'buddy_lat', 'buddy_lon'])
        except BuddySession.DoesNotExist:
            pass


class ChatConsumer(AsyncWebsocketConsumer):
    """Real-time chat between requester and buddy during a session."""

    async def connect(self):
        self.session_id = self.scope['url_route']['kwargs']['session_id']
        self.group_name = f'chat_{self.session_id}'
        user = self.scope['user']

        if not user.is_authenticated:
            await self.close()
            return

        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

    async def disconnect(self, close_code):
        await self.channel_layer.group_discard(self.group_name, self.channel_name)

    async def receive(self, text_data):
        try:
            data = json.loads(text_data)
        except json.JSONDecodeError:
            return

        message = data.get('message', '').strip()
        if not message:
            return

        saved = await self.save_message(message)
        await self.channel_layer.group_send(self.group_name, {
            'type': 'chat_message',
            'message': message,
            'sender_id': self.scope['user'].id,
            'sender_name': self.scope['user'].first_name,
            'timestamp': saved.timestamp.strftime('%H:%M'),
        })

    async def chat_message(self, event):
        await self.send(text_data=json.dumps({
            'type': 'chat',
            'message': event['message'],
            'sender_id': event['sender_id'],
            'sender_name': event['sender_name'],
            'timestamp': event['timestamp'],
        }))

    @database_sync_to_async
    def save_message(self, message):
        from .models import BuddySession, ChatMessage
        session = BuddySession.objects.get(pk=self.session_id)
        return ChatMessage.objects.create(
            session=session,
            sender=self.scope['user'],
            message=message,
        )


class NotificationConsumer(AsyncWebsocketConsumer):
    """Per-user channel — pushes buddy_request and request_accepted events."""

    async def connect(self):
        user = self.scope['user']
        if not user.is_authenticated:
            await self.close()
            return
        self.group_name = f'user_{user.id}'
        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

    async def disconnect(self, close_code):
        if hasattr(self, 'group_name'):
            await self.channel_layer.group_discard(self.group_name, self.channel_name)

    async def notify(self, event):
        await self.send(text_data=json.dumps(event['data']))
