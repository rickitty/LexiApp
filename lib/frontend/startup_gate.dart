import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Login.dart';
import 'HomePage.dart';
import 'TestScreen.dart'; // тут Test2Page = онбординг

class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  static const _kOnboardingDone = 'onboarding_done';

  Widget? _screen;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final onboardingDone = prefs.getBool(_kOnboardingDone) ?? false;

    if (token != null && token.isNotEmpty) {
      setState(() => _screen = const HomePage());
      return;
    }

    if (onboardingDone) {
      setState(() => _screen = const Login());
      return;
    }

    setState(() => _screen = const Test2Page());
  }

  @override
  Widget build(BuildContext context) {
    return _screen ??
        const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
