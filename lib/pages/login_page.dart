import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../config/app_config.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _status;

   Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      setState(() => _status = 'Enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _loading = true;
      _status = null;
    });
    try {
      final res = await http.post(
        Uri.parse('https://kirbilifesciences.com/urban-estates-api/login.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': 'check_user', 'mobile': phone}),
      );
      final data = jsonDecode(res.body);
      if (!mounted) return;
      if (data['success'] != true) {
        final pending = '${data['message']}'.toLowerCase().contains('pending');
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            content: Text(pending
                ? 'Your registration is pending. Please wait for admin approval.'
                : 'You are not registered. Please register.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
              if (!pending)
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, '/register');
                  },
                  child: const Text('Register'),
                ),
            ],
          ),
        );
        return;
      }
      await ApiService.sendOtp(phone);
      setState(() {
        _otpSent = true;
        _status = 'OTP sent to $phone';
      });
    } catch (e) {
      setState(() => _status = 'Failed to send OTP: $e');
    } finally {
      setState(() => _loading = false);
    }
  }
  Future<void> _verifyOtp() async {
    final phone = _phoneController.text.trim();
    final otp = _otpController.text.trim();
    if (otp.length != AppConfig.otpLength) {
      setState(() => _status = 'Enter the ${AppConfig.otpLength}-digit OTP.');
      return;
    }
    setState(() {
      _loading = true;
      _status = null;
    });
    try {
      await ApiService.verifyOtp(phone, otp);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/dashboard');
    } catch (e) {
      setState(() => _status = 'Invalid OTP or error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login - Dzitalinfo Real Estate')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              enabled: !_otpSent,
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                prefixText: '+91 ',
                border: OutlineInputBorder(),
              ),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: AppConfig.otpLength,
                decoration: const InputDecoration(
                  labelText: 'Enter SMS OTP',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (_status != null) ...[
              const SizedBox(height: 8),
              Text(_status!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : (_otpSent ? _verifyOtp : _sendOtp),
                child: Text(_loading
                    ? 'Please wait...'
                    : (_otpSent ? 'Verify OTP & Login' : 'Send OTP')),
              ),
            ),
            if (_otpSent)
              TextButton(
                onPressed: () => setState(() {
                  _otpSent = false;
                  _otpController.clear();
                }),
                child: const Text('Change Mobile Number'),
              ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/register'),
              child: const Text('New user? Create an account'),
            ),
          ],
        ),
      ),
    );
  }
}
