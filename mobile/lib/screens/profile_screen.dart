import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/auth_provider.dart';
import '../core/theme.dart';
import '../widgets/buddy_avatar.dart';
import '../widgets/star_rating.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  Future<void> _load() async {
    final args = ModalRoute.of(context)!.settings.arguments as Map?;
    Map<String, dynamic>? user;
    if (args != null && args['user'] != null) {
      user = Map<String, dynamic>.from(args['user'] as Map);
    } else {
      user = await ApiClient.getMe();
    }
    if (mounted) setState(() { _user = user; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: kNavy)));
    }
    if (_user == null) {
      return const Scaffold(body: Center(child: Text('User not found.')));
    }

    final user    = _user!;
    final myId    = context.read<AuthProvider>().userId;
    final isOwn   = user['id'] == myId;
    final rating  = (user['average_rating'] as num? ?? 0).toDouble();
    final reviews = user['review_count'] as int? ?? 0;
    final avail   = user['is_available_as_buddy'] as bool? ?? false;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            pinned: true,
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle),
                child: const Icon(Icons.chevron_left_rounded, color: kNavy),
              ),
            ),
            actions: [
              if (isOwn)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: TextButton(
                    onPressed: () => _showEditSheet(context),
                    child: const Text('Edit',
                        style: TextStyle(
                            color: kNavy, fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  // Avatar
                  BuddyAvatar(imageUrl: user['profile_picture'], size: 96),
                  const SizedBox(height: 12),

                  // Name
                  Text('${user['first_name']} ${user['last_name']}',
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w900, color: kNavy)),
                  const SizedBox(height: 6),

                  // Rating
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    StarDisplay(rating: rating, size: 18),
                    const SizedBox(width: 8),
                    Text('$rating ($reviews reviews)',
                        style: const TextStyle(fontSize: 14, color: kTextMuted)),
                  ]),
                  const SizedBox(height: 10),

                  // Availability badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    decoration: BoxDecoration(
                      color: avail
                          ? kGreen.withOpacity(0.15)
                          : kInputBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      avail ? 'Available as Buddy ✓' : 'Not currently available',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: avail ? kGreen : kTextMuted),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // About section
                  _Section(
                    title: 'About',
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: kLightBg, borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (user['program'] != null && (user['program'] as String).isNotEmpty)
                            _AboutRow(Icons.school_outlined, user['program']),
                          if (user['year_of_study_display'] != null)
                            _AboutRow(Icons.calendar_today_outlined, user['year_of_study_display']),
                          if (user['age'] != null)
                            _AboutRow(Icons.person_outline, 'Age ${user['age']}'),
                          if (user['bio'] != null && (user['bio'] as String).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(user['bio'],
                                style: const TextStyle(fontSize: 14, color: kNavy, height: 1.4)),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Logout (own profile only)
                  if (isOwn) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () async {
                          await context.read<AuthProvider>().logout();
                          if (context.mounted) {
                            Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
                          }
                        },
                        child: const Text('Sign Out',
                            style: TextStyle(color: kRed, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],

                  SizedBox(height: MediaQuery.of(context).padding.bottom + 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24, right: 24, top: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Edit Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kNavy)),
            const SizedBox(height: 16),
            const Text('Profile editing coming soon.',
                style: TextStyle(color: kTextMuted)),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title.toUpperCase(),
          style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700,
              color: kTextMuted, letterSpacing: 1.2)),
      const SizedBox(height: 10),
      child,
    ],
  );
}

class _AboutRow extends StatelessWidget {
  final IconData icon;
  final dynamic value;
  const _AboutRow(this.icon, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(children: [
      Icon(icon, size: 16, color: kTextMuted),
      const SizedBox(width: 8),
      Text(value.toString(),
          style: const TextStyle(fontSize: 14, color: kNavy)),
    ]),
  );
}
