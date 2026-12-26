import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const Color _navy = Color(0xFF062B55);
const Color _teal = Color(0xFF12A8B0);

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  bool _loading = false;

  Future<void> _popup(String text) => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(text),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
        ),
      );

  Future<void> _register() async {
    final name = _name.text.trim();
    final mobile = _mobile.text.trim();
    if (name.isEmpty || !RegExp(r'^\d{10}$').hasMatch(mobile)) {
      _popup('Enter name and 10-digit mobile number.');
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await http.post(
        Uri.parse('https://kirbilifesciences.com/urban-estates-api/users.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': 'register', 'name': name, 'mobile': mobile}),
      );
      final data = jsonDecode(res.body);
      if (!mounted) return;
      if (data['success'] == true) {
        await _popup('Registration successful. Please wait for admin approval.');
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
      } else {
        await _popup('${data['error'] ?? 'Registration failed'}');
      }
    } catch (e) {
      if (mounted) await _popup('Failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _input(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _navy),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create Account', style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 12),
            TextField(controller: _name, decoration: _input('Full Name', Icons.person)),
            const SizedBox(height: 14),
            TextField(controller: _mobile, keyboardType: TextInputType.phone, decoration: _input('Mobile Number', Icons.phone)),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _loading ? null : _register,
                child: Text(_loading ? 'Please wait...' : 'Register', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Already have an account?'),
                TextButton(
                  onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                  child: const Text('Login', style: TextStyle(color: _navy, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
