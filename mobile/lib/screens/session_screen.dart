import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/auth_provider.dart';
import '../core/theme.dart';
import '../widgets/buddy_avatar.dart';
import '../widgets/map_widget.dart';
import 'results_screen.dart' show EmergencyCircle;

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  Map<String, dynamic>? _session;
  bool _chatOpen = false;
  bool _loading  = true;

  LatLng? _myLocation;
  LatLng? _buddyLocation;

  WebSocketChannel? _locationWs;
  WebSocketChannel? _chatWs;
  StreamSubscription<Position>? _geoSub;
  Timer? _pollTimer;

  final _chatCtrl    = TextEditingController();
  final _chatScroll  = ScrollController();
  final List<Map<String, dynamic>> _messages = [];

  late int _sessionId;
  late int _myUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    _sessionId = args['session_id'] as int;
    _myUserId  = context.read<AuthProvider>().userId;
    if (_loading) _init();
  }

  Future<void> _init() async {
    final session = await ApiClient.getSession(_sessionId);
    if (!mounted) return;
    setState(() { _session = session; _loading = false; });
    await _connectWebSockets();
    _startLocation();
    _startPolling();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      final latest = await ApiClient.getSession(_sessionId);
      if (!mounted) return;
      final br = latest?['buddy_request'] as Map?;
      if (br?['status'] == 'completed') {
        _pollTimer?.cancel();
        Navigator.pushReplacementNamed(context, '/rate', arguments: {
          'session_id': _sessionId,
          'session': latest,
        });
      }
    });
  }

  Future<void> _connectWebSockets() async {
    // Location WS
    _locationWs = WebSocketChannel.connect(
      Uri.parse(await ApiClient.wsUrl('/ws/session/$_sessionId/location/')),
    );
    _locationWs!.stream.listen((raw) {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['type'] == 'location_update' && data['user_id'] != _myUserId) {
        if (mounted) {
          setState(() => _buddyLocation =
              LatLng((data['lat'] as num).toDouble(), (data['lon'] as num).toDouble()));
        }
      }
    }, onError: (_) {});

    // Chat WS
    _chatWs = WebSocketChannel.connect(
      Uri.parse(await ApiClient.wsUrl('/ws/session/$_sessionId/chat/')),
    );
    _chatWs!.stream.listen((raw) {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['type'] == 'chat') {
        if (mounted) {
          setState(() => _messages.add(data));
          _scrollToBottom();
        }
      }
    }, onError: (_) {});
  }

  Future<void> _startLocation() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) await Geolocator.requestPermission();
      _geoSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
      ).listen((pos) {
        final lat = pos.latitude, lon = pos.longitude;
        if (mounted) setState(() => _myLocation = LatLng(lat, lon));
        _locationWs?.sink.add(jsonEncode({'type': 'location_update', 'lat': lat, 'lon': lon}));
      });
    } catch (_) {}
  }

  void _sendMessage() {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    _chatWs?.sink.add(jsonEncode({'message': text}));
    _chatCtrl.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScroll.hasClients) {
        _chatScroll.animateTo(_chatScroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _endSession() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('End Session'),
        content: const Text('Are you sure you want to end this buddy session?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End', style: TextStyle(color: kRed)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _pollTimer?.cancel();
    await ApiClient.endSession(_sessionId);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/rate', arguments: {'session_id': _sessionId, 'session': _session});
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _locationWs?.sink.close();
    _chatWs?.sink.close();
    _geoSub?.cancel();
    _chatCtrl.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: kNavy)));
    }

    final br        = _session!['buddy_request'] as Map;
    final myId      = _myUserId;
    final requester = br['requester'] as Map;
    final buddy     = br['buddy'] as Map;
    final other     = requester['id'] == myId ? buddy : requester;
    final dest      = br['destination'] as String;
    final rating    = (other['average_rating'] as num).toDouble();

    return Scaffold(
      body: Stack(
        children: [
          // ── Map ────────────────────────────────────────────────────────
          Positioned.fill(
            child: BBMap(
              userLocation: _myLocation,
              buddyLocation: _buddyLocation,
              showLine: _myLocation != null && _buddyLocation != null,
            ),
          ),

          // ── Top bar ────────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 44, height: 44,
                      decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle),
                      child: const Icon(Icons.chevron_left_rounded, color: kNavy, size: 26),
                    ),
                  ),
                  EmergencyCircle(onTap: () => Navigator.pushNamed(context, '/emergency')),
                ],
              ),
            ),
          ),

          // ── Bottom info card ───────────────────────────────────────────
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 30, offset: Offset(0, -8))],
              ),
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(color: kInputBg, borderRadius: BorderRadius.circular(2))),

                  // Buddy header
                  Row(children: [
                    BuddyAvatar(imageUrl: other['profile_picture'], size: 64),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text('${other['first_name']} ${other['last_name']}',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: kNavy)),
                          const SizedBox(width: 6),
                          const Icon(Icons.star_rounded, color: kYellow, size: 16),
                          Text(rating.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 14, color: kTextMuted)),
                        ]),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/profile', arguments: {'user': other}),
                          child: const Text('Profile',
                              style: TextStyle(fontSize: 13, color: kTextMuted, decoration: TextDecoration.underline)),
                        ),
                      ]),
                    ),
                  ]),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: kInputBg, thickness: 1.5),
                  ),

                  // Location info
                  Row(children: [
                    const Icon(Icons.location_on_outlined, size: 22, color: kNavy),
                    const SizedBox(width: 10),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(dest, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kNavy)),
                      Text(
                        _buddyLocation != null ? 'Buddy location live' : 'Waiting for buddy location…',
                        style: const TextStyle(fontSize: 12, color: kTextMuted),
                      ),
                    ]),
                  ]),

                  const SizedBox(height: 10),

                  // Info bullets
                  if (other['program'] != null && other['program'].isNotEmpty)
                    _Bullet(other['program']),
                  if (other['year_of_study_display'] != null)
                    _Bullet(other['year_of_study_display']),
                  if (other['age'] != null) _Bullet('Age ${other['age']}'),

                  const SizedBox(height: 8),

                  // ── Action bar ─────────────────────────────────────────
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: kInputBg, width: 1)),
                    ),
                    padding: EdgeInsets.fromLTRB(
                        0, 12, 0, MediaQuery.of(context).padding.bottom + 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _ActionItem(icon: Icons.phone_outlined, label: 'Call', onTap: () {}),
                        _ActionItem(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'Chat',
                          active: _chatOpen,
                          onTap: () => setState(() => _chatOpen = !_chatOpen),
                        ),
                        _ActionItem(icon: Icons.close_rounded, label: 'End', onTap: _endSession),
                        _ActionItem(
                          icon: Icons.flag_outlined,
                          label: 'Report',
                          onTap: () => _showReport(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Chat panel ─────────────────────────────────────────────────
          if (_chatOpen) _buildChatPanel(context, other),
        ],
      ),
    );
  }

  Widget _buildChatPanel(BuildContext context, Map other) {
    return Positioned(
      left: 0, right: 0, bottom: 0,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.55,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [BoxShadow(color: Color(0x20000000), blurRadius: 30)],
        ),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Chat with ${other['first_name']}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kNavy)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: kTextMuted),
                    onPressed: () => setState(() => _chatOpen = false),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: kInputBg),

            // Messages
            Expanded(
              child: ListView.builder(
                controller: _chatScroll,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (_, i) {
                  final m   = _messages[i];
                  final me  = m['sender_id'] == _myUserId;
                  return Align(
                    alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.72),
                      decoration: BoxDecoration(
                        color: me ? kNavy : kInputBg,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(me ? 18 : 4),
                          bottomRight: Radius.circular(me ? 4 : 18),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          if (!me)
                            Text(m['sender_name'] ?? '',
                                style: const TextStyle(fontSize: 11, color: kTextMuted, fontWeight: FontWeight.w600)),
                          Text(m['message'] ?? '',
                              style: TextStyle(fontSize: 14, color: me ? Colors.white : kNavy)),
                          Text(m['timestamp'] ?? '',
                              style: TextStyle(fontSize: 10, color: me ? Colors.white60 : kTextMuted)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Input
            Container(
              padding: EdgeInsets.fromLTRB(
                  16, 10, 16, MediaQuery.of(context).padding.bottom + 12),
              decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: kInputBg))),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _chatCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Type a message…',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _sendMessage,
                  child: Container(
                    width: 44, height: 44,
                    decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle),
                    child: const Icon(Icons.send_rounded, color: kNavy, size: 20),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  void _showReport(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Report User',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kRed)),
            const SizedBox(height: 12),
            const Text('Reports are reviewed by Campus Safety.',
                style: TextStyle(color: kTextMuted)),
            const SizedBox(height: 20),
            for (final reason in ['Harassment', 'No show / late', 'Unsafe behaviour', 'Other'])
              ListTile(
                title: Text(reason),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report submitted. Campus Safety will review it.'),
                        backgroundColor: kGreen),
                  );
                },
              ),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  const _ActionItem({required this.icon, required this.label, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 24, color: active ? kYellow : kNavy),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? kYellow : kNavy)),
      ],
    ),
  );
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(children: [
      const Text('• ', style: TextStyle(color: kTextMuted)),
      Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kNavy)),
    ]),
  );
}

