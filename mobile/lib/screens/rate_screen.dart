import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/bb_button.dart';
import '../widgets/buddy_avatar.dart';
import '../widgets/star_rating.dart';

class RateScreen extends StatefulWidget {
  const RateScreen({super.key});
  @override
  State<RateScreen> createState() => _RateScreenState();
}

class _RateScreenState extends State<RateScreen> {
  int _overall      = 5;
  int _friendliness = 4;
  int _helpfulness  = 4;
  final _reviewCtrl = TextEditingController();
  bool _loading     = false;

  @override
  void dispose() {
    _reviewCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(int sessionId) async {
    setState(() => _loading = true);
    final ok = await ApiClient.submitReview(
      sessionId: sessionId,
      overall: _overall,
      friendliness: _friendliness,
      helpfulness: _helpfulness,
      text: _reviewCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Thank you for your review!'),
            backgroundColor: kGreen),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Error submitting review. Please try again.'),
            backgroundColor: kRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final args      = ModalRoute.of(context)!.settings.arguments as Map;
    final sessionId = args['session_id'] as int;
    final session   = args['session'] as Map?;
    final br        = session?['buddy_request'] as Map?;
    final other     = br?['buddy'] as Map? ?? br?['requester'] as Map?;

    return Scaffold(
      backgroundColor: kLightBg,
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(children: [
                      BuddyAvatar(
                          imageUrl: other?['profile_picture'], size: 56),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Rate your experience with',
                              style:
                                  TextStyle(fontSize: 14, color: kTextMuted)),
                          Text(
                            other != null
                                ? '${other['first_name']} ${other['last_name']}'
                                : 'Your Buddy',
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: kNavy),
                          ),
                        ],
                      ),
                    ]),
                    const SizedBox(height: 32),

                    // Overall
                    _RatingRow(
                      label: 'Overall',
                      initial: _overall,
                      onChanged: (v) => setState(() => _overall = v),
                    ),
                    const SizedBox(height: 16),

                    // Friendliness
                    _RatingRow(
                      label: 'Friendliness',
                      initial: _friendliness,
                      onChanged: (v) => setState(() => _friendliness = v),
                    ),
                    const SizedBox(height: 16),

                    // Helpfulness
                    _RatingRow(
                      label: 'Helpfulness',
                      initial: _helpfulness,
                      onChanged: (v) => setState(() => _helpfulness = v),
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Divider(color: kInputBg, thickness: 1.5),
                    ),

                    // Written review
                    TextField(
                      controller: _reviewCtrl,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: 'Write a review…',
                        filled: true,
                        fillColor: kInputBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Dark bottom panel
          Container(
            decoration: const BoxDecoration(
              color: kNavy,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
                24, 20, 24, MediaQuery.of(context).padding.bottom + 24),
            child: BBButton(
              label: 'Submit',
              loading: _loading,
              onTap: () => _submit(sessionId),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  final String label;
  final int initial;
  final ValueChanged<int> onChanged;

  const _RatingRow({
    required this.label,
    required this.initial,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: kNavy)),
        StarPicker(initial: initial, onChanged: onChanged),
      ],
    );
  }
}
