import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/auth_provider.dart';
import '../widgets/bb_button.dart';
import 'login_screen.dart' show BackBtn;

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _firstCtrl  = TextEditingController();
  final _lastCtrl   = TextEditingController();
  final _emailCtrl  = TextEditingController();
  final _pass1Ctrl  = TextEditingController();
  final _pass2Ctrl  = TextEditingController();
  bool _obscure1    = true;
  bool _obscure2    = true;
  bool _loading     = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_firstCtrl, _lastCtrl, _emailCtrl, _pass1Ctrl, _pass2Ctrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_pass1Ctrl.text != _pass2Ctrl.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final err = await context.read<AuthProvider>().register(
      email: _emailCtrl.text.trim(),
      firstName: _firstCtrl.text.trim(),
      lastName: _lastCtrl.text.trim(),
      password: _pass1Ctrl.text,
      password2: _pass2Ctrl.text,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      setState(() { _error = err; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kLightBg,
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BackBtn(onTap: () => Navigator.pop(context)),
                    ),
                    const SizedBox(height: 16),

                    Container(
                      width: 160,
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.06),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text('🤝', style: TextStyle(fontSize: 65)),
                      ),
                    ),
                    const SizedBox(height: 24),

                    const Text("LET'S GET PROTECTED",
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: kNavy)),
                    const SizedBox(height: 4),
                    const Text('SIGN UP',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: kTextMuted,
                            letterSpacing: 2)),
                    const SizedBox(height: 24),

                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: kRed.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: kRed.withOpacity(0.3)),
                        ),
                        child: Text(_error!,
                            style:
                                const TextStyle(color: kRed, fontSize: 13)),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Name row
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _firstCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(hintText: 'First Name'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _lastCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(hintText: 'Last Name'),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),

                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'UofT Email',
                        prefixIcon: Icon(Icons.person_outline, color: kTextMuted),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: _pass1Ctrl,
                      obscureText: _obscure1,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline, color: kTextMuted),
                        suffixIcon: IconButton(
                          icon: Icon(
                              _obscure1
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: kTextMuted),
                          onPressed: () =>
                              setState(() => _obscure1 = !_obscure1),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: _pass2Ctrl,
                      obscureText: _obscure2,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: 'Re-enter Password',
                        prefixIcon: const Icon(Icons.lock_outline, color: kTextMuted),
                        suffixIcon: IconButton(
                          icon: Icon(
                              _obscure2
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: kTextMuted),
                          onPressed: () =>
                              setState(() => _obscure2 = !_obscure2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),

          Container(
            decoration: const BoxDecoration(
              color: kNavy,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
                24, 28, 24, MediaQuery.of(context).padding.bottom + 24),
            child: Column(
              children: [
                BBButton(
                    label: 'SIGN UP', onTap: _submit, loading: _loading),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () =>
                      Navigator.pushReplacementNamed(context, '/login'),
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(
                          fontSize: 14, color: Color(0x99FFFFFF)),
                      children: [
                        TextSpan(text: 'Already have an account? '),
                        TextSpan(
                          text: 'Login',
                          style: TextStyle(
                              color: kYellow,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: kYellow),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
