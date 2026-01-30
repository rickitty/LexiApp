import 'package:LexiApp/backend/mongoDB.dart';
import 'package:flutter/material.dart';

class ResetPasswordPage extends StatefulWidget {
  final String email;
  final String code;
  const ResetPasswordPage({super.key, required this.email, required this.code});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _pass1 = TextEditingController();
  final _pass2 = TextEditingController();
  bool _ob1 = true, _ob2 = true;

  @override
  void dispose() {
    _pass1.dispose();
    _pass2.dispose();
    super.dispose();
  }

  void _reset() async {
    if (!_formKey.currentState!.validate()) return;
    final res = await Database.resetPassword(
      widget.email,
      widget.code,
      _pass1.text,
    );
    if (!mounted) return;
    if (res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message ?? '${widget.email} құпия сөз өзгертілді'),
        ),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(res.message ?? 'Қате')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Құпия сөзді қалпына келтіру'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Өзіңіз есте сақтайтын құпия сөзді еңгізіңіз',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass1,
                obscureText: _ob1,
                decoration: InputDecoration(
                  labelText: 'Жаңа құпия сөз',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_ob1 ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _ob1 = !_ob1),
                  ),
                  helperText: '8 таңба болуы керек',
                ),
                validator: (v) {
                  final value = v ?? '';
                  if (value.length < 8) return 'Минималды 8 таңба';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass2,
                obscureText: _ob2,
                decoration: InputDecoration(
                  labelText: 'Құпия сөзді растаңыз',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_ob2 ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _ob2 = !_ob2),
                  ),
                ),
                validator: (v) {
                  if (v != _pass1.text) return 'Құпия сөздер тең емес';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _reset,
                child: const Text('Құпия сөзді қалпына келтіру'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
