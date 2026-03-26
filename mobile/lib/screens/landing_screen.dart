import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../widgets/bb_button.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // ── Animated beacon graphic ──────────────────────────────────
              SizedBox(
                width: 200,
                height: 130,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // top-left dot
                    Positioned(
                      top: 0, left: 20,
                      child: _BeaconDot(size: 52, dotColor: Colors.white.withOpacity(0.25)),
                    ),
                    // center shield dot (main)
                    Positioned(
                      top: 30, left: 74,
                      child: _BeaconDot(size: 68, dotColor: Colors.white.withOpacity(0.28), innerColor: kYellow, innerSize: 20),
                    ),
                    // right dot
                    Positioned(
                      top: 16, right: 0,
                      child: _BeaconDot(size: 52, dotColor: Colors.white.withOpacity(0.20)),
                    ),
                    // bottom dot
                    Positioned(
                      bottom: 0, left: 100,
                      child: _BeaconDot(size: 52, dotColor: Colors.white.withOpacity(0.20)),
                    ),
                    // dashed lines (simple)
                    Positioned.fill(
                      child: CustomPaint(painter: _DashedLinesPainter()),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Title ────────────────────────────────────────────────────
              const Text(
                'BUDDY\nBEACON',
                style: TextStyle(
                  fontSize: 58,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.0,
                  letterSpacing: -1.5,
                ),
              ),

              const Spacer(flex: 3),

              // ── Actions ──────────────────────────────────────────────────
              BBButton(
                label: 'Sign in with UTORID',
                bg: const Color(0xFF2A2E4E),
                fg: Colors.white,
                icon: const Icon(Icons.vpn_key_rounded, size: 20, color: Colors.white),
                onTap: () => _showSsoInfo(context),
              ),
              const SizedBox(height: 14),
              BBButton(
                label: 'Sign Up with UofT email',
                bg: kYellow,
                fg: kNavy,
                icon: const Icon(Icons.mail_outline_rounded, size: 20, color: kNavy),
                onTap: () => Navigator.pushNamed(context, '/signup'),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/login'),
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 14, color: Color(0x99FFFFFF)),
                    children: [
                      TextSpan(text: 'Already have an account? '),
                      TextSpan(
                        text: 'Login',
                        style: TextStyle(
                          color: kYellow,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          decorationColor: kYellow,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  void _showSsoInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('UTORID SSO'),
        content: const Text(
          'UTORID SSO requires UofT CAS integration.\n\nPlease use email login for now.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/login');
            },
            child: const Text('Go to Login'),
          ),
        ],
      ),
    );
  }
}

// ── Helper widgets ─────────────────────────────────────────────────────────────

class _BeaconDot extends StatelessWidget {
  final double size;
  final Color dotColor;
  final Color innerColor;
  final double innerSize;

  const _BeaconDot({
    required this.size,
    required this.dotColor,
    this.innerColor = Colors.white,
    this.innerSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
      child: Center(
        child: Container(
          width: innerSize,
          height: innerSize,
          decoration: BoxDecoration(color: innerColor, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _DashedLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = kYellow.withOpacity(0.6)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    void drawDashed(Offset a, Offset b) {
      final total = (b - a).distance;
      final dir   = (b - a) / total;
      double d    = 0;
      bool draw   = true;
      while (d < total) {
        final seg = draw ? 6.0 : 4.0;
        final end = d + seg > total ? total : d + seg;
        if (draw) canvas.drawLine(a + dir * d, a + dir * end, paint);
        d += seg;
        draw = !draw;
      }
    }

    // top-left → center
    drawDashed(const Offset(46, 26), const Offset(108, 64));
    // center → right
    drawDashed(const Offset(142, 64), const Offset(182, 42));
    // center → bottom
    drawDashed(const Offset(108, 98), const Offset(126, 115));
  }

  @override
  bool shouldRepaint(_) => false;
}
