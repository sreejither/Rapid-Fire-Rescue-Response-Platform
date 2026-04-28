import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _phoneController = TextEditingController();
  String _verificationId = '';
  bool _otpSent = false;
  bool _loading = false;
  String _error = '';

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    
    if (phone.isEmpty || phone.length < 10) {
      setState(() => _error = 'Enter a valid phone number');
      return;
    }
    setState(() { _loading = true; _error = ''; });

    await AuthService.sendOtp(
      phoneNumber: '+91$phone', // Adjust country code as needed
      onCodeSent: (id) {
        setState(() { _verificationId = id; _otpSent = true; _loading = false; });
      },
      onError: (e) {
        setState(() { _error = e; _loading = false; });
      },
    );
  }

  Future<void> _verifyOtp(String code) async {
    setState(() { _loading = true; _error = ''; });
    final success = await AuthService.verifyOtp(
      verificationId: _verificationId,
      smsCode: code,
    );
    if (success && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_phone', '+91${_phoneController.text.trim()}');
      
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else {
      setState(() { _error = 'Invalid OTP. Please try again.'; _loading = false; });
    }
  }

  Future<void> _devLogin() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final result = await ApiService.devLogin();
      if (result['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_token', result['token']);
        await prefs.setString('user_id', result['userId']);
        await prefs.setString('user_phone', '+91${_phoneController.text.trim()}');

        if (mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
        }
      } else {
        setState(() { _error = 'Dev login failed'; _loading = false; });
      }
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0000), Color(0xFF2D0000), Color(0xFF0D0D0D)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),
                  // Logo + Title
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFE53935).withOpacity(0.15),
                            border: Border.all(color: const Color(0xFFE53935), width: 2),
                          ),
                          child: const Icon(Icons.local_fire_department,
                              color: Color(0xFFE53935), size: 44),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Fire Alert',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Emergency Response System',
                          style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.5)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 52),

                  if (!_otpSent) ...[
                    const Text('Phone Number',
                        style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.12)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                            child: Text('+91',
                                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 16)),
                          ),
                          Container(width: 1, height: 24, color: Colors.white.withOpacity(0.15)),
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                                hintText: '9876543210',
                                hintStyle: TextStyle(color: Colors.white.withOpacity(0.25)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _sendOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53935),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Text('Send OTP',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton(
                        onPressed: _loading ? null : _devLogin,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE53935),
                          side: const BorderSide(color: Color(0xFFE53935), width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Skip / Dev Login',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ] else ...[
                    const Text('Enter OTP',
                        style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Sent to +91 ${_phoneController.text}',
                        style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 13)),
                    const SizedBox(height: 24),
                    Center(
                      child: Pinput(
                        length: 6,
                        onCompleted: _verifyOtp,
                        defaultPinTheme: PinTheme(
                          width: 50,
                          height: 56,
                          textStyle: const TextStyle(
                              fontSize: 20, color: Colors.white, fontWeight: FontWeight.w700),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withOpacity(0.2)),
                          ),
                        ),
                        focusedPinTheme: PinTheme(
                          width: 50,
                          height: 56,
                          textStyle: const TextStyle(
                              fontSize: 20, color: Colors.white, fontWeight: FontWeight.w700),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE53935), width: 2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_loading)
                      const Center(child: CircularProgressIndicator(color: Color(0xFFE53935))),
                    TextButton(
                      onPressed: () => setState(() { _otpSent = false; _error = ''; }),
                      child: Text('← Change number',
                          style: TextStyle(color: Colors.white.withOpacity(0.5))),
                    ),
                  ],

                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53935).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE53935).withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Color(0xFFE53935), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(_error,
                                  style: const TextStyle(color: Color(0xFFE53935), fontSize: 13))),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
