import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/auth_provider.dart';
import '../widgets/bb_button.dart';
import '../widgets/map_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  LatLng? _userLocation;
  final _mapCtrl = MapController();
  final _destCtrl = TextEditingController();
  DateTime? _selectedTime;
  bool _fetchingAddress = false;
  bool _panelExpanded = true;
  List<dynamic> _incomingRequests = [];
  int? _respondingId;
  WebSocketChannel? _notifWs;
  StreamSubscription? _notifSub;

  @override
  void initState() {
    super.initState();
    _requestLocation();
    _loadIncoming();
    _connectNotifications();
  }

  Future<void> _connectNotifications() async {
    _notifWs = WebSocketChannel.connect(
      Uri.parse(await ApiClient.wsUrl('/ws/notifications/')),
    );
    _notifSub = _notifWs!.stream.listen((raw) {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final type = data['type'] as String?;
      if (type == 'buddy_request') {
        _loadIncoming();
      } else if (type == 'request_accepted') {
        final session = data['session'] as Map<String, dynamic>;
        if (mounted) {
          Navigator.pushNamed(context, '/session', arguments: {
            'session_id': session['id'],
            'session': session,
          });
        }
      }
    }, onError: (_) {}, onDone: () {
      // reconnect after a short delay if still mounted
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) _connectNotifications();
      });
    });
  }

  Future<void> _loadIncoming() async {
    final reqs = await ApiClient.getIncomingRequests();
    if (mounted) setState(() => _incomingRequests = reqs);
  }

  Future<void> _respond(int requestId, String action) async {
    setState(() => _respondingId = requestId);
    final result = await ApiClient.respondToRequest(requestId, action);
    if (!mounted) return;
    setState(() => _respondingId = null);
    if (result['status'] == 200) {
      if (action == 'accept') {
        final session = result['data'] as Map<String, dynamic>;
        Navigator.pushNamed(context, '/session', arguments: {
          'session_id': session['id'],
          'session': session,
        });
      }
      _loadIncoming();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to respond. Try again.'), backgroundColor: kRed),
      );
    }
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _notifWs?.sink.close();
    _mapCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  void _recenter() {
    if (_userLocation != null) {
      _mapCtrl.move(_userLocation!, 16);
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_userLocation == null) return;
    setState(() => _fetchingAddress = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=${_userLocation!.latitude}&lon=${_userLocation!.longitude}&format=json',
      );
      final resp = await http.get(uri, headers: {'User-Agent': 'BuddyBeacon/1.0'});
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final name = data['display_name'] as String? ?? 'Current Location';
        _destCtrl.text = name.split(',').take(2).join(',').trim();
      } else {
        _destCtrl.text = 'Current Location';
      }
    } catch (_) {
      _destCtrl.text = 'Current Location';
    }
    if (mounted) setState(() => _fetchingAddress = false);
  }

  Future<void> _requestLocation() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() => _userLocation = LatLng(pos.latitude, pos.longitude));
      }
    } catch (_) {}
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 7)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: kNavy, secondary: kYellow),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: kNavy, secondary: kYellow),
        ),
        child: child!,
      ),
    );
    if (time == null) return;
    setState(() {
      _selectedTime = DateTime(
          date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _search() {
    final dest = _destCtrl.text.trim();
    if (dest.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a destination.')),
      );
      return;
    }
    Navigator.pushNamed(context, '/results', arguments: {
      'destination': dest,
      'requested_time': (_selectedTime ?? DateTime.now()).toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final bottomPad = MediaQuery.of(context).viewPadding.bottom;
    const collapsedH = 88.0;
    const expandedH  = 380.0;

    return Scaffold(
      body: Stack(
        children: [
          // ── Full-screen map ──────────────────────────────────────────────
          Positioned.fill(
            child: BBMap(userLocation: _userLocation, controller: _mapCtrl),
          ),

          // ── Top bar ──────────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _TopBtn(
                    icon: Icons.person_outline_rounded,
                    bg: kYellow,
                    fg: kNavy,
                    onTap: () => Navigator.pushNamed(context, '/profile'),
                  ),
                  _TopBtn(
                    icon: Icons.my_location_rounded,
                    bg: Colors.white,
                    fg: kNavy,
                    onTap: _recenter,
                  ),
                  _TopBtn(
                    icon: Icons.notifications_rounded,
                    bg: kRed,
                    fg: Colors.white,
                    onTap: () => Navigator.pushNamed(context, '/emergency'),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom panel (fixed two-state) ───────────────────────────────
          Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              width: double.infinity,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              height: (_panelExpanded ? expandedH : collapsedH) + bottomPad,
              clipBehavior: Clip.hardEdge,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 30, offset: Offset(0, -8))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Handle + greeting — always tappable, toggles panel
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _panelExpanded = !_panelExpanded),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Center(
                            child: Container(
                              width: 40, height: 4,
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                  color: kInputBg, borderRadius: BorderRadius.circular(2)),
                            ),
                          ),
                          Text(
                            'Hello, ${user?['first_name'] ?? ''} 👋',
                            style: const TextStyle(
                                fontSize: 26, fontWeight: FontWeight.w900, color: kNavy),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Form — disabled + invisible when collapsed
                  IgnorePointer(
                    ignoring: !_panelExpanded,
                    child: AnimatedOpacity(
                      opacity: _panelExpanded ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(24, 8, 24, bottomPad + 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Incoming buddy requests
                            if (_incomingRequests.isNotEmpty) ...[
                              const Text('BUDDY REQUESTS',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                                      color: kTextMuted, letterSpacing: 1.2)),
                              const SizedBox(height: 8),
                              for (final req in _incomingRequests)
                                _IncomingRequestCard(
                                  request: req,
                                  loading: _respondingId == req['id'],
                                  onAccept: () => _respond(req['id'] as int, 'accept'),
                                  onDecline: () => _respond(req['id'] as int, 'decline'),
                                ),
                              const Divider(height: 24, color: kInputBg, thickness: 1.5),
                            ],

                            TextField(
                              controller: _destCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Where Do You Need a Buddy?',
                                prefixIcon: Icon(Icons.search_rounded, color: kTextMuted),
                              ),
                            ),
                            const SizedBox(height: 10),

                            GestureDetector(
                              onTap: _useCurrentLocation,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: kNavy.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_fetchingAddress)
                                      const SizedBox(
                                        width: 14, height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: kNavy),
                                      )
                                    else
                                      const Icon(Icons.my_location_rounded, size: 14, color: kNavy),
                                    const SizedBox(width: 6),
                                    const Text('Use my location',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kNavy)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            GestureDetector(
                              onTap: _pickTime,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                decoration: BoxDecoration(
                                    color: kInputBg, borderRadius: BorderRadius.circular(30)),
                                child: Row(
                                  children: [
                                    const Icon(Icons.edit_calendar_outlined, color: kTextMuted, size: 20),
                                    const SizedBox(width: 12),
                                    Text(
                                      _selectedTime != null
                                          ? '${_selectedTime!.day}/${_selectedTime!.month}  ${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}'
                                          : 'When Do You Need a Buddy?',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: _selectedTime != null ? kNavy : kTextMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            BBButton(label: 'Search', onTap: _search),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomingRequestCard extends StatelessWidget {
  final Map request;
  final bool loading;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  const _IncomingRequestCard({
    required this.request,
    required this.loading,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final requester = request['requester'] as Map? ?? {};
    final dest = request['destination'] as String? ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kLightBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kYellow, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.person_outline_rounded, size: 16, color: kNavy),
            const SizedBox(width: 6),
            Text(
              '${requester['first_name'] ?? ''} ${requester['last_name'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy, fontSize: 15),
            ),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.location_on_outlined, size: 14, color: kTextMuted),
            const SizedBox(width: 4),
            Expanded(
              child: Text(dest,
                  style: const TextStyle(fontSize: 13, color: kTextMuted),
                  overflow: TextOverflow.ellipsis),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 42,
                child: ElevatedButton(
                  onPressed: loading ? null : onAccept,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy, foregroundColor: Colors.white,
                    elevation: 0, shape: const StadiumBorder(),
                  ),
                  child: loading
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Accept', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 42,
                child: OutlinedButton(
                  onPressed: loading ? null : onDecline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kNavy,
                    side: const BorderSide(color: kInputBg, width: 1.5),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Decline', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _TopBtn extends StatelessWidget {
  final IconData icon;
  final Color bg, fg;
  final VoidCallback onTap;
  const _TopBtn({required this.icon, required this.bg, required this.fg, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: bg.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Icon(icon, color: fg, size: 24),
      ),
    );
  }
}
