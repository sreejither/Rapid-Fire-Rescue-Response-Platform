import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static ConfirmationResult? _confirmationResult; // For Web

  /// Send OTP to phone number
  static Future<void> sendOtp({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    try {
      if (kIsWeb) {
        // Web: Use signInWithPhoneNumber
        _confirmationResult = await _auth.signInWithPhoneNumber(
          phoneNumber,
          RecaptchaVerifier(
            auth: FirebaseAuthPlatform.instance,
            container: 'recaptcha-container', // This ID must exist in HTML
            size: RecaptchaVerifierSize.compact,
            theme: RecaptchaVerifierTheme.dark,
          ),
        );
        onCodeSent('WEB_FLOW');
      } else {
        // Mobile: Use verifyPhoneNumber
        await _auth.verifyPhoneNumber(
          phoneNumber: phoneNumber,
          timeout: const Duration(seconds: 60),
          verificationCompleted: (PhoneAuthCredential credential) async {
            await _signInWithCredential(credential);
          },
          verificationFailed: (FirebaseAuthException e) {
            onError(e.message ?? 'Verification failed');
          },
          codeSent: (String verificationId, int? resendToken) {
            onCodeSent(verificationId);
          },
          codeAutoRetrievalTimeout: (String verificationId) {},
        );
      }
    } catch (e) {
      onError(e.toString());
    }
  }

  /// Verify OTP and sign in
  static Future<bool> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      UserCredential userCred;
      if (kIsWeb && _confirmationResult != null) {
        userCred = await _confirmationResult!.confirm(smsCode);
      } else {
        final credential = PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: smsCode,
        );
        userCred = await _auth.signInWithCredential(credential);
      }
      
      final idToken = await userCred.user?.getIdToken();
      if (idToken == null) return false;

      // Exchange Firebase token for our backend JWT
      final result = await ApiService.verifyFirebaseToken(idToken);
      if (result['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_token', result['token']);
        await prefs.setString('user_id', result['userId']);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Verify OTP Error: $e');
      return false;
    }
  }

  /// Sign out
  static Future<void> signOut() async {
    await _auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_token');
    await prefs.remove('user_id');
  }

  static User? get currentUser => _auth.currentUser;

  /// Private helper for automatic sign-in on mobile
  static Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final userCred = await _auth.signInWithCredential(credential);
      final idToken = await userCred.user?.getIdToken();
      if (idToken != null) {
        final result = await ApiService.verifyFirebaseToken(idToken);
        if (result['success'] == true) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_token', result['token']);
          await prefs.setString('user_id', result['userId']);
        }
      }
    } catch (e) {
      debugPrint('Auto sign-in error: $e');
    }
  }
}
