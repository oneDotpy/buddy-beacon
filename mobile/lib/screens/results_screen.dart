import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/bb_button.dart';
import '../widgets/buddy_avatar.dart';
import '../widgets/map_widget.dart';
import '../widgets/star_rating.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});
  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List<dynamic> _buddies = [];
  bool _loading = true;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final buddies = await ApiClient.getAvailableBuddies();
    if (mounted) setState(() { _buddies = buddies; _loading = false; });
  }

  void _selectBuddy() {
    if (_selectedIndex == null) return;
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    final buddy = _buddies[_selectedIndex!];
    Navigator.pushNamed(context, '/request', arguments: {
      'buddy': buddy,
      'destination': args['destination'],
      'requested_time': args['requested_time'],
    });
  }

  @override
  Widget build(BuildContext context) {
    // Fake buddy scatter around UofT for the map
    final offsets = [
      [0.002, 0.001], [0.0015, -0.002], [-0.001, 0.003], [-0.0025, -0.001],
    ];
    final extraLocs = List.generate(
      _buddies.length,
      (i) => LatLng(
        kUofTCenter.latitude  + offsets[i % offsets.length][0],
        kUofTCenter.longitude + offsets[i % offsets.length][1],
      ),
    );

    return Scaffold(
      body: Stack(
        children: [
          // Map
          Positioned.fill(
            child: BBMap(extraBuddies: extraLocs),
          ),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  BackCircle(onTap: () => Navigator.pop(context)),
                  EmergencyCircle(
                      onTap: () => Navigator.pushNamed(context, '/emergency')),
                ],
              ),
            ),
          ),

          // Bottom card
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.56),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 30, offset: Offset(0, -8))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle
                  Container(
                    width: 40, height: 4,
                    margin: const EdgeInsets.only(top: 16, bottom: 8),
                    decoration: BoxDecoration(color: kInputBg, borderRadius: BorderRadius.circular(2)),
                  ),

                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(color: kNavy),
                    )
                  else if (_buddies.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Column(children: [
                        Text('😕', style: TextStyle(fontSize: 40)),
                        SizedBox(height: 12),
                        Text('No buddies available right now',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kNavy)),
                        SizedBox(height: 6),
                        Text('Try a different time or check back soon.',
                            style: TextStyle(color: kTextMuted, fontSize: 14)),
                      ]),
                    )
                  else ...[
                    Flexible(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shrinkWrap: true,
                        itemCount: _buddies.length,
                        itemBuilder: (_, i) {
                          final b = _buddies[i];
                          final selected = _selectedIndex == i;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedIndex = i),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              margin: const EdgeInsets.only(bottom: 2),
                              decoration: BoxDecoration(
                                color: selected ? kLightBg : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(children: [
                                BuddyAvatar(imageUrl: b['profile_picture']),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${b['first_name']} ${b['last_name']}',
                                        style: const TextStyle(
                                            fontSize: 17, fontWeight: FontWeight.w800, color: kNavy),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(children: [
                                        StarDisplay(rating: (b['average_rating'] as num).toDouble()),
                                        const SizedBox(width: 6),
                                        Text(
                                          b['average_rating'].toString(),
                                          style: const TextStyle(fontSize: 12, color: kTextMuted),
                                        ),
                                        const SizedBox(width: 8),
                                        const Text('|', style: TextStyle(color: kTextMuted)),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () => Navigator.pushNamed(
                                              context, '/profile',
                                              arguments: {'user': b}),
                                          child: const Text('View Profile',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: kTextMuted,
                                                  decoration: TextDecoration.underline)),
                                        ),
                                      ]),
                                    ],
                                  ),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          24, 16, 24, MediaQuery.of(context).padding.bottom + 20),
                      child: Column(
                        children: [
                          if (_selectedIndex == null)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 10),
                              child: Text('Tap a buddy above to select them',
                                  style: TextStyle(fontSize: 13, color: kTextMuted)),
                            ),
                          BBButton(
                            label: 'Select Buddy',
                            onTap: _selectedIndex != null ? _selectBuddy : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BackCircle extends StatelessWidget {
  final VoidCallback onTap;
  const BackCircle({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 44, height: 44,
      decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle),
      child: const Icon(Icons.chevron_left_rounded, color: kNavy, size: 26),
    ),
  );
}

class EmergencyCircle extends StatelessWidget {
  final VoidCallback onTap;
  const EmergencyCircle({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 48, height: 48,
      decoration: BoxDecoration(
        color: kRed,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: kRed.withOpacity(0.4), blurRadius: 8)],
      ),
      child: const Icon(Icons.notifications_rounded, color: Colors.white, size: 22),
    ),
  );
}
