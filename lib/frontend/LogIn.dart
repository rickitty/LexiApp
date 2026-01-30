import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:LexiApp/backend/mongoDB.dart';
import 'package:LexiApp/main_navigation.dart';
import 'package:LexiApp/frontend/app_theme.dart';

import 'SignUp.dart';
import 'forgot_password/forgot_password_email.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _keyForm = GlobalKey<FormState>();
  final _usernameOrEmailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _ob = true;
  bool _loading = false;

  static const _primary = Color(0xFFB388FF);
  static const _bg = Color(0xFFF8F6FF);
  static const _logoUrl = 'https://i.ibb.co/7JKdT3yB/logo222.png';

  @override
  void dispose() {
    _usernameOrEmailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF5F2FF),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _primary.withOpacity(.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _primary.withOpacity(.9), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      suffixIcon: suffix,
    );
  }

  Future<void> _login() async {
    if (_loading) return;
    if (!_keyForm.currentState!.validate()) return;

    setState(() => _loading = true);

    final id = _usernameOrEmailController.text.trim();
    final pass = _passwordController.text.trim();

    final res = await Database.login(id, pass);
    if (!mounted) return;

    if (res.ok) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_done', true);

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Main()),
        (route) => false,
      );
    } else {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message ?? 'Ошибка входа')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light(), // ✅ только light
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _logoUrl,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 64,
                      height: 64,
                      color: _primary.withOpacity(.15),
                      child: const Icon(Icons.auto_stories, size: 28),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Lexi',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                'Кіру арқылы оқу материалдарыңызға қол жеткізіңіз.',
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 18),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: _primary.withOpacity(.14),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Form(
                  key: _keyForm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: null, // ✅ active tab
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 42),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Sign in'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextButton(
                              onPressed: _loading
                                  ? null
                                  : () {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(builder: (_) => const SignUp()),
                                      );
                                    },
                              child: const Text('Sign up'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _usernameOrEmailController,
                        decoration: _dec('Email немесе Username'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Жолды толтырыңыз!' : null,
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _passwordController,
                        obscureText: _ob,
                        decoration: _dec(
                          'Password',
                          suffix: IconButton(
                            icon: Icon(_ob ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _ob = !_ob),
                          ),
                        ),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Құпия сөзді еңгізіңіз' : null,
                      ),

                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => ForgotPasswordPage()),
                                  );
                                },
                          child: const Text(
                            'Құпия сөзді ұмытыңыз ба?',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),

                      const SizedBox(height: 6),

                      ElevatedButton(
                        onPressed: _loading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Кіру', style: TextStyle(color: Colors.white)),
                      ),

                      const SizedBox(height: 14),
                      
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
