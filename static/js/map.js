// Buddy Beacon — Leaflet map utilities
// UofT St. George campus center
const UOFT_CENTER = [43.6629, -79.3957];
const DEFAULT_ZOOM = 16;

let map = null;
let userMarker = null;
let buddyMarker = null;
let pathLine = null;

function initMap(containerId, center = UOFT_CENTER, zoom = DEFAULT_ZOOM) {
  map = L.map(containerId, { zoomControl: false }).setView(center, zoom);

  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '© OpenStreetMap contributors',
    maxZoom: 19,
  }).addTo(map);

  // Zoom control bottom-right
  L.control.zoom({ position: 'bottomright' }).addTo(map);

  return map;
}

function createUserIcon() {
  return L.divIcon({
    html: '<div class="map-marker-user"><div class="dot"></div></div>',
    iconSize: [48, 48],
    iconAnchor: [24, 24],
    className: '',
  });
}

function createBuddyIcon() {
  return L.divIcon({
    html: '<div class="map-marker-buddy"><div class="dot"></div></div>',
    iconSize: [48, 48],
    iconAnchor: [24, 24],
    className: '',
  });
}

function setUserMarker(lat, lon) {
  if (!map) return;
  if (userMarker) {
    userMarker.setLatLng([lat, lon]);
  } else {
    userMarker = L.marker([lat, lon], { icon: createUserIcon() }).addTo(map);
  }
}

function setBuddyMarker(lat, lon) {
  if (!map) return;
  if (buddyMarker) {
    buddyMarker.setLatLng([lat, lon]);
  } else {
    buddyMarker = L.marker([lat, lon], { icon: createBuddyIcon() }).addTo(map);
  }
  updatePathLine();
}

function updatePathLine() {
  if (!userMarker || !buddyMarker) return;
  const userLatLon  = userMarker.getLatLng();
  const buddyLatLon = buddyMarker.getLatLng();
  if (pathLine) {
    pathLine.setLatLngs([userLatLon, buddyLatLon]);
  } else {
    pathLine = L.polyline([userLatLon, buddyLatLon], {
      color: '#0A0E2E',
      weight: 2,
      dashArray: '6 4',
    }).addTo(map);
  }
}

function addBuddyDots(buddies) {
  // buddies: array of {lat, lon, name}
  buddies.forEach(b => {
    if (b.lat && b.lon) {
      L.marker([b.lat, b.lon], { icon: createBuddyIcon() })
        .bindPopup(b.name)
        .addTo(map);
    }
  });
}

// Watch & broadcast current user location
function watchLocation(onUpdate) {
  if (!navigator.geolocation) return;
  return navigator.geolocation.watchPosition(
    pos => onUpdate(pos.coords.latitude, pos.coords.longitude),
    err => console.warn('Geolocation error:', err),
    { enableHighAccuracy: true, maximumAge: 3000, timeout: 10000 }
  );
}

// Try to get current location and center map
function centerOnUser() {
  if (!navigator.geolocation || !map) return;
  navigator.geolocation.getCurrentPosition(pos => {
    const { latitude: lat, longitude: lon } = pos.coords;
    map.setView([lat, lon], DEFAULT_ZOOM);
    setUserMarker(lat, lon);
  });
}
