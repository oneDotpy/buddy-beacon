// Buddy Beacon — Session WebSocket logic (location + chat)
// Expects: SESSION_ID, USER_ID, CURRENT_USER_ID to be defined before this script loads.

(function () {
  'use strict';

  const WS_BASE = (location.protocol === 'https:' ? 'wss' : 'ws') + '://' + location.host;
  let locationSocket = null;
  let chatSocket = null;
  let geoWatchId = null;

  // ── Location WebSocket ───────────────────────────────────────────────────────

  function connectLocation() {
    locationSocket = new WebSocket(`${WS_BASE}/ws/session/${SESSION_ID}/location/`);

    locationSocket.onopen = () => {
      console.log('[Location WS] connected');
      startWatchingPosition();
    };

    locationSocket.onmessage = (e) => {
      const data = JSON.parse(e.data);
      if (data.type === 'location_update' && data.user_id !== CURRENT_USER_ID) {
        setBuddyMarker(data.lat, data.lon);
        updateBuddyLocationText(data.lat, data.lon);
      }
    };

    locationSocket.onclose = () => {
      console.log('[Location WS] disconnected — retrying in 3s');
      setTimeout(connectLocation, 3000);
    };

    locationSocket.onerror = (err) => console.error('[Location WS] error', err);
  }

  function startWatchingPosition() {
    geoWatchId = watchLocation((lat, lon) => {
      setUserMarker(lat, lon);
      if (locationSocket && locationSocket.readyState === WebSocket.OPEN) {
        locationSocket.send(JSON.stringify({ type: 'location_update', lat, lon }));
      }
    });
  }

  function updateBuddyLocationText(lat, lon) {
    const el = document.getElementById('buddy-location-text');
    if (el) el.textContent = `${lat.toFixed(4)}, ${lon.toFixed(4)}`;
  }

  // ── Chat WebSocket ────────────────────────────────────────────────────────────

  function connectChat() {
    chatSocket = new WebSocket(`${WS_BASE}/ws/session/${SESSION_ID}/chat/`);

    chatSocket.onopen = () => console.log('[Chat WS] connected');

    chatSocket.onmessage = (e) => {
      const data = JSON.parse(e.data);
      if (data.type === 'chat') {
        appendMessage(data.sender_id, data.sender_name, data.message, data.timestamp);
      }
    };

    chatSocket.onclose = () => {
      console.log('[Chat WS] disconnected — retrying in 3s');
      setTimeout(connectChat, 3000);
    };

    chatSocket.onerror = (err) => console.error('[Chat WS] error', err);
  }

  function appendMessage(senderId, senderName, message, timestamp) {
    const container = document.getElementById('chat-messages');
    if (!container) return;

    const isSent = senderId === CURRENT_USER_ID;
    const el = document.createElement('div');
    el.className = `chat-msg ${isSent ? 'sent' : 'received'}`;
    el.innerHTML = `
      ${!isSent ? `<strong style="font-size:11px;opacity:.7;">${senderName}</strong><br>` : ''}
      ${escapeHtml(message)}
      <div class="msg-time">${timestamp}</div>
    `;
    container.appendChild(el);
    container.scrollTop = container.scrollHeight;
  }

  function escapeHtml(str) {
    return str
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  // ── Chat UI ───────────────────────────────────────────────────────────────────

  function setupChatUI() {
    const form = document.getElementById('chat-form');
    const input = document.getElementById('chat-input');
    if (!form || !input) return;

    form.addEventListener('submit', (e) => {
      e.preventDefault();
      const msg = input.value.trim();
      if (!msg) return;
      if (chatSocket && chatSocket.readyState === WebSocket.OPEN) {
        chatSocket.send(JSON.stringify({ message: msg }));
        input.value = '';
      }
    });
  }

  // ── Chat panel toggle ─────────────────────────────────────────────────────────

  function setupPanelToggles() {
    const chatBtn   = document.getElementById('action-chat');
    const chatPanel = document.getElementById('chat-panel');

    if (chatBtn && chatPanel) {
      chatBtn.addEventListener('click', () => {
        chatPanel.classList.toggle('hidden');
        if (!chatPanel.classList.contains('hidden')) {
          document.getElementById('chat-input')?.focus();
          document.getElementById('chat-messages').scrollTop = 999999;
        }
      });
    }
  }

  // ── Boot ──────────────────────────────────────────────────────────────────────

  document.addEventListener('DOMContentLoaded', () => {
    initMap('map');
    centerOnUser();
    connectLocation();
    connectChat();
    setupChatUI();
    setupPanelToggles();
  });

})();
