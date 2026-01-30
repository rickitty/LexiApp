import 'package:LexiApp/backend/mongoDB.dart';
import 'package:flutter/material.dart';
import 'verify_code.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordEmailPageState();
}

class _ForgotPasswordEmailPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailCtrl.text.trim();
    final res = await Database.sendResetCode(email);
    if (res.ok) {
      if (res.devCode != null) {
        debugPrint('$email поштасына арналған код : ${res.devCode}');
      }
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => VerifyCodePage(email: email, sentCode: -1),
          ),
        );
      }
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(res.message ?? 'Код жіберілмеді')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Forgot password?'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    'https://i.ibb.co/7JKdT3yB/logo222.png',
                    // 'https://i.ibb.co.com/9x0J1fD/logo.png'
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                ),
              ),

              const SizedBox(height: 18),
              const Text(
                "Уайымдама! Тіркелгіңізге байланысты электрондық поштаны енгізіңіз.",
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,

                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'email еңізіңіз';
                  final ok = RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value);
                  return ok ? null : 'Некорректный email';
                },
              ),

              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _sendCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple[100],
                  minimumSize: Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Код жіберу'),
              ),
            ],
          ),
        ),
      ),
      backgroundColor: Colors.white,
    );
  }
}
