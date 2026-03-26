import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/auth_provider.dart';
import 'core/theme.dart';
import 'screens/landing_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/results_screen.dart';
import 'screens/request_screen.dart';
import 'screens/session_screen.dart';
import 'screens/rate_screen.dart';
import 'screens/emergency_screen.dart';
import 'screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  final auth = AuthProvider();
  await auth.init();

  runApp(
    ChangeNotifierProvider.value(
      value: auth,
      child: const BuddyBeaconApp(),
    ),
  );
}

class BuddyBeaconApp extends StatelessWidget {
  const BuddyBeaconApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthProvider>().isLoggedIn;
    return MaterialApp(
      title: 'Buddy Beacon',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      initialRoute: isLoggedIn ? '/home' : '/',
      routes: {
        '/':          (_) => const LandingScreen(),
        '/login':     (_) => const LoginScreen(),
        '/signup':    (_) => const SignupScreen(),
        '/home':      (_) => const HomeScreen(),
        '/results':   (_) => const ResultsScreen(),
        '/request':   (_) => const RequestScreen(),
        '/session':   (_) => const SessionScreen(),
        '/rate':      (_) => const RateScreen(),
        '/emergency': (_) => const EmergencyScreen(),
        '/profile':   (_) => const ProfileScreen(),
      },
    );
  }
}
