import 'package:flutter/material.dart';
import '../services/appwrite_service.dart';

class OtpLoginScreen extends StatefulWidget {
  const OtpLoginScreen({super.key});

  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  String? _sentPhone;
  bool _loading = false;
  String? _error;

  Future<void> _sendOtp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final phone = await AppwriteService.instance.sendPhoneOtp(_phoneController.text.trim());
      setState(() => _sentPhone = phone);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_sentPhone == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AppwriteService.instance.verifyPhoneOtp(_sentPhone!, _otpController.text.trim());
      if (mounted) Navigator.pushReplacementNamed(context, '/profile');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Phone OTP Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _phoneController,
              enabled: _sentPhone == null && !_loading,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (+91...)'),
            ),
            const SizedBox(height: 12),
            if (_sentPhone == null)
              FilledButton(
                onPressed: _loading ? null : _sendOtp,
                child: const Text('Send OTP'),
              )
            else ...[
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Enter 6-digit OTP'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loading ? null : _verifyOtp,
                child: const Text('Verify & Continue'),
              ),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _sentPhone = null;
                          _otpController.clear();
                          _error = null;
                        }),
                child: const Text('Change phone number'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
          ],
        ),
      ),
    );
  }
}
