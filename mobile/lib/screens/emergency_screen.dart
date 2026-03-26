import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});
  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen>
    with SingleTickerProviderStateMixin {
  double? _lat, _lon;
  bool _sending = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _grabLocation();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
    _pulse = Tween(begin: 0.95, end: 1.05).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _grabLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) setState(() { _lat = pos.latitude; _lon = pos.longitude; });
    } catch (_) {}
  }

  Future<void> _trigger(String alertType) async {
    setState(() => _sending = true);
    final ok = await ApiClient.triggerEmergency(
        alertType: alertType, lat: _lat, lon: _lon);
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: kYellow,
          title: const Text('Alert Sent!',
              style: TextStyle(fontWeight: FontWeight.w900, color: kNavy)),
          content: const Text(
            'Campus Safety and Emergency Services have been notified.\nStay safe!',
            style: TextStyle(color: kNavy),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('OK', style: TextStyle(color: kNavy, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Failed to send alert. Check your connection.'),
            backgroundColor: kRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kYellow,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              // Back button
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44, height: 44,
                    decoration: const BoxDecoration(color: kNavy, shape: BoxShape.circle),
                    child: const Icon(Icons.chevron_left_rounded,
                        color: Colors.white, size: 26),
                  ),
                ),
              ),

              const Spacer(),

              // Title
              const Text(
                'EMERGENCY',
                style: TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 24),

              // Pulsing bell
              ScaleTransition(
                scale: _pulse,
                child: const Text('🔔', style: TextStyle(fontSize: 96)),
              ),

              const Spacer(),

              // Buttons
              _EmergencyBtn(
                label: 'For Myself',
                loading: _sending,
                onTap: () => _trigger('myself'),
              ),
              const SizedBox(height: 14),
              _EmergencyBtn(
                label: 'For my Buddy',
                loading: _sending,
                onTap: () => _trigger('buddy'),
              ),
              const SizedBox(height: 20),

              const Text(
                '* This will notify Campus Safety and Emergency Services',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: Color(0x99000000)),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmergencyBtn extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onTap;
  const _EmergencyBtn({required this.label, required this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white.withOpacity(0.55),
          foregroundColor: kNavy,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: loading
            ? const SizedBox(width: 22, height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: kNavy))
            : Text(label,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: kNavy)),
      ),
    );
  }
}
