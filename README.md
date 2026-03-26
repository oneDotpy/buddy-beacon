# Buddy Beacon

A peer-to-peer campus safety escort app for University of Toronto students. Buddy Beacon lets students request a walking companion for late-night trips across campus, with real-time location sharing, in-session chat, and a one-tap emergency alert, all within the UofT community.

---

## Inspiration

Walking alone at night on a large university campus is a real safety concern for students. Existing solutions (campus walk programs, security escorts) have limited availability and long wait times. Buddy Beacon addresses this by connecting students directly with trusted peers who are already nearby and willing to walk together. The goal is safety through community: every student can be a buddy.

---

## What It Does

- **Find a Buddy**:Search for available students near your destination and requested time
- **Send a Request**:Request a specific buddy; they get a real-time push notification instantly
- **Live Session**:Once accepted, both users share live GPS locations on a shared map
- **In-App Chat**:Communicate with your buddy during the session
- **Emergency Alert**:One-tap SOS that logs your location and notifies Campus Safety
- **Reviews**:After each session, both parties rate each other on friendliness and helpfulness
- **Buddy Profiles**:View program, year, rating history, and bio before requesting

---

## Tech Stack

### Backend
| Layer | Technology |
|---|---|
| Framework | Django 5 + Django REST Framework |
| Real-time | Django Channels (WebSockets) + Redis channel layer |
| Auth | JWT via `djangorestframework-simplejwt` |
| Database | SQLite (dev) / PostgreSQL (prod) |
| ASGI server | Daphne |

### Mobile
| Layer | Technology |
|---|---|
| Framework | Flutter (iOS + Android) |
| Maps | flutter_map (OpenStreetMap, no API key required) |
| Location | geolocator |
| WebSockets | web_socket_channel |
| State | Provider |
| Secure storage | flutter_secure_storage |

---

## Project Structure

```
buddy-beacon/
├── accounts/        # Custom User model (UofT email only), JWT auth
├── buddies/         # BuddyRequest, BuddySession, ChatMessage, WS consumers
├── reviews/         # Post-session reviews with per-category ratings
├── emergency/       # EmergencyAlert model + API
├── buddy_beacon/    # Django settings, ASGI config, JWT WS middleware
└── mobile/          # Flutter app
    └── lib/
        ├── core/        # ApiClient, AuthProvider, theme
        ├── screens/     # home, session, results, request, profile, review…
        └── widgets/     # BBButton, BBMap, BuddyAvatar
```

---

## How to Run

### Prerequisites
- Python 3.9+
- Flutter 3.x (`flutter --version`)
- Redis (for WebSocket channel layer):`brew install redis && brew services start redis`

### Backend

```bash
# 1. Clone and enter the project
git clone <repo-url>
cd buddy-beacon

# 2. Create and activate virtual environment
python3 -m venv venv
source venv/bin/activate

# 3. Install dependencies
pip install -r requirements.txt

# 4. Apply migrations
python manage.py migrate

# 5. Create a superuser (for admin access at /admin)
python manage.py createsuperuser

# 6. Run the development server
python manage.py runserver
```

Backend runs at `http://127.0.0.1:8000`
Admin panel at `http://127.0.0.1:8000/admin`

### Mobile (Flutter)

```bash
cd mobile

# Install packages
flutter pub get

# Run on iOS Simulator (ensure Xcode is installed)
flutter run

# Run on a specific device
flutter run -d <device-id>
```

> Make sure the backend is running first. For a real device (not simulator), update `kBaseUrl` in `mobile/lib/core/api_client.dart` to your machine's local IP address.

---

## Key Design Decisions

- **UofT-only accounts**:email must end in `@mail.utoronto.ca` or `@utoronto.ca`, keeping the network trusted
- **WebSocket push notifications**:buddy requests and session acceptances arrive instantly via Django Channels, no polling
- **JWT passed as query param**:WebSocket connections authenticate via `?token=<access_token>` since Flutter uses JWT, not session cookies
- **OpenStreetMap**:no Google Maps API key required; fully open-source map tiles

---

## API Overview

| Method | Endpoint | Description |
|---|---|---|
| POST | `/api/register/` | Register new UofT account |
| POST | `/api/token/` | Login, returns JWT pair |
| GET | `/api/buddies/available/` | List available buddies |
| POST | `/buddies/api/requests/` | Create buddy request |
| GET | `/buddies/api/requests/incoming/` | List incoming pending requests |
| POST | `/buddies/api/requests/:id/respond/` | Accept or decline a request |
| POST | `/buddies/api/sessions/:id/end/` | End an active session |
| POST | `/reviews/api/reviews/` | Submit a post-session review |
| POST | `/emergency/api/emergency/` | Trigger emergency alert |

### WebSocket Endpoints
| URL | Description |
|---|---|
| `ws/session/:id/location/` | Real-time GPS exchange during a session |
| `ws/session/:id/chat/` | In-session messaging |
| `ws/notifications/` | Per-user push notifications (buddy requests, acceptances) |

---

## Built By

**Hackathon team**
- Ahnaf Keenan Ardhito
- Muhammad Yusuf Pasha

**Continued development by** Keenan Ardhito
