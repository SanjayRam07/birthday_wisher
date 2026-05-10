import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:googleapis/calendar/v3.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:googleapis_auth/googleapis_auth.dart' show AuthClient;

class AuthService with ChangeNotifier {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      CalendarApi.calendarReadonlyScope,
    ],
  );
  
  User? _user;
  bool _isGuestMode = false;

  User? get user => _user;
  bool get isGuestMode => _isGuestMode;
  bool get isLoggedIn => (_user != null) || _isGuestMode;

  AuthService() {
    _checkAuthState();
    _checkGuestMode();
  }

  void _checkAuthState() {
    try {
      _auth.authStateChanges().listen((User? user) {
        _user = user;
        notifyListeners();
      });
    } catch (e) {
      debugPrint('Firebase Auth not available: $e');
    }
  }

  Future<void> _checkGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    _isGuestMode = prefs.getBool('guest_mode') ?? false;
    notifyListeners();
  }

  Future<bool> signInWithGoogle() async {
    try {
      debugPrint('DEBUG: Starting Google Sign In...');
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        debugPrint('DEBUG: Google Sign In returned null (user cancelled)');
        return false;
      }

      debugPrint('DEBUG: Google User: ${googleUser.email}');
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      debugPrint('DEBUG: ID Token exists: ${googleAuth.idToken != null}');
      debugPrint('DEBUG: Access Token exists: ${googleAuth.accessToken != null}');

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      debugPrint('DEBUG: Signing into Firebase...');
      await _auth.signInWithCredential(credential);
      debugPrint('DEBUG: Firebase Sign In Success');
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('guest_mode', false);
      _isGuestMode = false;
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('DEBUG: Detailed Error: $e');
      return false;
    }
  }

  Future<bool> signInAsGuest() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('guest_mode', true);
      _isGuestMode = true;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error signing in as guest: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Error signing out from Firebase: $e');
    }
    
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('Error signing out from Google: $e');
    }
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guest_mode', false);
    _isGuestMode = false;
    
    notifyListeners();
  }

  Future<GoogleSignInAccount?> get googleUser => _googleSignIn.signInSilently();

  Future<AuthClient?> get calendarClient => _googleSignIn.authenticatedClient();
}
