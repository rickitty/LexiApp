import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:LexiApp/backend/mongoDB.dart';
import 'package:LexiApp/main_navigation.dart';

import 'Login.dart';
import 'package:LexiApp/frontend/app_theme.dart';

class SignUp extends StatefulWidget {
  const SignUp({super.key});

  @override
  State<SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<SignUp> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _checkPasswordController = TextEditingController();

  bool _ob1 = true, _ob2 = true;
  bool _loading = false;

  static const _primary = Color(0xFFB388FF);
  static const _bg = Color(0xFFF8F6FF);
  static const _logoUrl = 'https://i.ibb.co/7JKdT3yB/logo222.png';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    _checkPasswordController.dispose();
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

  Future<void> _register() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final email = _emailController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    final success = await Database.register(email, username, password);

    if (!mounted) return;
    if (!success) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Регистрация не удалась")),
      );
      return;
    }

    final loginRes = await Database.login(email, password);
    if (!mounted) return;

    if (loginRes.ok) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_done', true);

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Main()),
        (route) => false,
      );
    } else {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loginRes.message ?? "Login error")),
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
                'Тіркеліп, мәтіндерді сақтаңыз және оқу дағдыңызды дамытыңыз.',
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
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: _loading
                                  ? null
                                  : () {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(builder: (_) => const Login()),
                                      );
                                    },
                              child: const Text('Sign in'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: null, // ✅ active tab
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 42),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Sign up'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _emailController,
                        decoration: _dec('Email'),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final s = (v ?? '').trim();
                          if (s.isEmpty) return 'Введите email';
                          final ok = RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(s);
                          if (!ok) return 'Некорректный email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _usernameController,
                        decoration: _dec('Username'),
                        validator: (v) {
                          final s = (v ?? '').trim();
                          if (s.length < 3) return 'Минимум 3 символа';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _passwordController,
                        obscureText: _ob1,
                        decoration: _dec(
                          'Password',
                          suffix: IconButton(
                            icon: Icon(_ob1 ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _ob1 = !_ob1),
                          ),
                        ),
                        validator: (v) {
                          final s = v ?? '';
                          if (s.length < 6) return 'Минимум 6 символов';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _checkPasswordController,
                        obscureText: _ob2,
                        decoration: _dec(
                          'Repeat password',
                          suffix: IconButton(
                            icon: Icon(_ob2 ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _ob2 = !_ob2),
                          ),
                        ),
                        validator: (v) =>
                            (v != _passwordController.text) ? 'Құпия сөздер тең емес' : null,
                      ),

                      const SizedBox(height: 14),

                      ElevatedButton(
                        onPressed: _loading ? null : _register,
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
                            : const Text('Тіркелу', style: TextStyle(color: Colors.white)),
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
