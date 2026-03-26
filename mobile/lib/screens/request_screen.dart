import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/bb_button.dart';
import '../widgets/buddy_avatar.dart';
import '../widgets/map_widget.dart';
import 'results_screen.dart' show BackCircle, EmergencyCircle;

class RequestScreen extends StatefulWidget {
  const RequestScreen({super.key});
  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen> {
  bool _loading = false;

  Future<void> _sendRequest(
      Map buddy, String destination, String requestedTime) async {
    setState(() => _loading = true);
    final result = await ApiClient.createBuddyRequest(
      buddyId: buddy['id'],
      destination: destination,
      requestedTime: requestedTime,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (result['status'] == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request sent to ${buddy['first_name']}!'),
          backgroundColor: kGreen,
        ),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Failed to send request. Try again.'),
            backgroundColor: kRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    final buddy       = args['buddy'] as Map;
    final destination = args['destination'] as String;
    final reqTime     = args['requested_time'] as String;
    final rating      = (buddy['average_rating'] as num).toDouble();

    return Scaffold(
      body: Stack(
        children: [
          // Map
          Positioned.fill(
            child: BBMap(extraBuddies: [kUofTCenter]),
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
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 30, offset: Offset(0, -8))],
              ),
              padding: EdgeInsets.fromLTRB(
                  24, 28, 24, MediaQuery.of(context).padding.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle
                  Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(color: kInputBg, borderRadius: BorderRadius.circular(2))),

                  // Buddy header
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Text('${buddy['first_name']} ${buddy['last_name']}',
                                  style: const TextStyle(
                                      fontSize: 22, fontWeight: FontWeight.w900, color: kNavy)),
                              const SizedBox(width: 8),
                              const Icon(Icons.star_rounded, color: kYellow, size: 18),
                              Text(rating.toStringAsFixed(1),
                                  style: const TextStyle(fontSize: 15, color: kTextMuted)),
                            ]),
                            const SizedBox(height: 4),
                            const Text('Wants to be Your Buddy!',
                                style: TextStyle(fontSize: 14, color: kTextMuted)),
                          ],
                        ),
                      ),
                      BuddyAvatar(imageUrl: buddy['profile_picture'], size: 56),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Destination badge
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                        color: kLightBg, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      const Icon(Icons.location_on_outlined, color: kNavy, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(destination,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: kNavy))),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // Info bullets
                  _InfoBullet(buddy['program']),
                  _InfoBullet(buddy['year_of_study_display']),
                  if (buddy['age'] != null) _InfoBullet('Age ${buddy['age']}'),

                  const SizedBox(height: 12),

                  // View profile
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/profile',
                          arguments: {'user': buddy}),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: kInputBg, borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('View Profile',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Buttons
                  Row(children: [
                    Expanded(
                      child: BBButton(
                        label: 'Send Request',
                        loading: _loading,
                        onTap: () => _sendRequest(buddy, destination, reqTime),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: BBOutlineButton(
                        label: 'Cancel',
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBullet extends StatelessWidget {
  final dynamic value;
  const _InfoBullet(this.value);
  @override
  Widget build(BuildContext context) {
    if (value == null || value.toString().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        const Text('• ', style: TextStyle(color: kTextMuted, fontSize: 15)),
        Text(value.toString(),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kNavy)),
      ]),
    );
  }
}
