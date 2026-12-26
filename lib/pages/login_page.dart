import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import '../config/app_config.dart';

const Color _navy = Color(0xFF062B55);
const Color _teal = Color(0xFF12A8B0);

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

  void _blocked(bool pending) {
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
  }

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
        _blocked('${data['message']}'.toLowerCase().contains('pending'));
        return;
      }
      await ApiService.sendOtp(phone);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _status = 'OTP sent to $phone';
      });
    } catch (e) {
      if (mounted) setState(() => _status = 'Failed to send OTP: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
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
      await ApiService.verifyOtp(_phoneController.text.trim(), otp);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/dashboard');
    } catch (e) {
      if (mounted) setState(() => _status = 'Invalid OTP or error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _input(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _navy),
        counterText: '',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              height: 320,
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_navy, Color(0xFF0B6FA4)]),
                borderRadius: BorderRadius.vertical(bottom: Radius.elliptical(220, 50)),
                border: Border(bottom: BorderSide(color: _teal, width: 6)),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.apartment, color: Colors.white, size: 80),
                  SizedBox(height: 8),
                  Text('URBAN ESTATE', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                  SizedBox(height: 6),
                  Text('Your Dream Property\nOur Priority', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 15)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    enabled: !_otpSent,
                    decoration: _input('Mobile Number', Icons.phone),
                  ),
                  if (_otpSent) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      maxLength: AppConfig.otpLength,
                      decoration: _input('Enter SMS OTP', Icons.lock),
                    ),
                  ],
                  if (_status != null) ...[
                    const SizedBox(height: 10),
                    Text(_status!, style: const TextStyle(color: Colors.redAccent)),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _loading ? null : (_otpSent ? _verifyOtp : _sendOtp),
                      child: Text(
                        _loading ? 'Please wait...' : (_otpSent ? 'Verify OTP & Login' : 'Send OTP'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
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
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text("Don't have an account?"),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(context, '/register'),
                        child: const Text('Register', style: TextStyle(color: _teal, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
