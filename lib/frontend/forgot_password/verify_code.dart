import 'dart:async';
import 'package:LexiApp/backend/mongoDB.dart';
import 'package:flutter/material.dart';
import 'reset_password.dart';

class VerifyCodePage extends StatefulWidget {
  final String email;
  final int sentCode;

  const VerifyCodePage({
    super.key,
    required this.email,
    required this.sentCode,
  });

  @override
  State<VerifyCodePage> createState() => _VerifyCodePageState();
}

class _VerifyCodePageState extends State<VerifyCodePage> {
  final _codeCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  int _seconds = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _seconds = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds == 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    final code = _codeCtrl.text.trim();
    final res = await Database.verifyCode(widget.email, code);
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResetPasswordPage(email: widget.email, code: code),
        ),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(res.message ?? 'Код қате')));
    }
  }

  Future<void> _resend() async {
    final res = await Database.sendResetCode(widget.email);
    if (!mounted) return;
    if (res.ok) {
      if (res.devCode != null) {
        debugPrint('${widget.email} поштасына арналған код : ${res.devCode}');
      }
      _startTimer();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Код қайта жіберілді')));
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
        title: const Text('Forgot password?'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'email ге код жіберілді',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                "Код ${widget.email} поштасын жіберілді",
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _codeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Pin Code',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                maxLength: 4,
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.length != 4) return '4 сан еңгізіңіз';
                  if (!RegExp(r'^\d{4}$').hasMatch(value)) return 'Тек сан';
                  return null;
                },
              ),
              const SizedBox(height: 8),

              ElevatedButton(onPressed: _verify, child: const Text('Тексеру')),
              const SizedBox(height: 8),
              Center(
                child: _seconds > 0
                    ? Text(
                        'Кодты қайта жіберу 00:${_seconds.toString().padLeft(2, '0')}',
                      )
                    : TextButton(
                        onPressed: _resend,
                        child: const Text('Кодты қайта жіберіңіз'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
