import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
        await _popup('Registration successful. Admin approval vache varaku wait cheyandi.');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register - Dzitalinfo Real Estate')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _mobile, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile Number', border: OutlineInputBorder())),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _register,
                child: Text(_loading ? 'Please wait...' : 'Register'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
