import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GoogleAuthService {
  static const String _clientId = 'YOUR_CLIENT_ID.apps.googleusercontent.com';
  static const List<String> _scopesList = [
    'https://www.googleapis.com/auth/spreadsheets',
    'https://www.googleapis.com/auth/drive.file',
  ];

  final GoogleSignIn _googleSignIn;
  final FlutterSecureStorage _secureStorage;
  GoogleSignInAccount? _currentUser;
  String? _accessToken;
  DateTime? _tokenExpiry;

  GoogleAuthService()
      : _googleSignIn = GoogleSignIn(
          clientId: _clientId,
          scopes: _scopesList,
        ),
        _secureStorage = const FlutterSecureStorage();

  GoogleSignInAccount? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  Future<void> initialize() async {
    await _silentSignIn();
  }

  Future<bool> _silentSignIn() async {
    try {
      final signedIn = await _googleSignIn.isSignedIn();
      if (signedIn) {
        _currentUser = await _googleSignIn.signInSilently();
        if (_currentUser != null) {
          await _loadTokenFromStorage();
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('Silent sign-in error: $e');
      return false;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    try {
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser != null) {
        await _saveTokenToStorage();
        return _currentUser;
      }
      return null;
    } catch (e) {
      debugPrint('Sign-in error: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      _currentUser = null;
      _accessToken = null;
      _tokenExpiry = null;
      await _secureStorage.delete(key: 'google_access_token');
      await _secureStorage.delete(key: 'google_token_expiry');
    } catch (e) {
      debugPrint('Sign-out error: $e');
    }
  }

  Future<void> disconnect() async {
    try {
      await _googleSignIn.disconnect();
      _currentUser = null;
      _accessToken = null;
      _tokenExpiry = null;
      await _secureStorage.delete(key: 'google_access_token');
      await _secureStorage.delete(key: 'google_token_expiry');
    } catch (e) {
      debugPrint('Disconnect error: $e');
    }
  }

  Future<String?> getValidToken() async {
    if (_currentUser == null) {
      return null;
    }

    if (_accessToken != null && _tokenExpiry != null) {
      if (DateTime.now().isBefore(_tokenExpiry!.subtract(const Duration(minutes: 5)))) {
        return _accessToken;
      }
    }

    await _refreshToken();
    return _accessToken;
  }

  Future<void> _refreshToken() async {
    try {
      final auth = await _currentUser?.authentication;
      _accessToken = auth?.accessToken;
      
      _accessToken = await _currentUser?.authHeaders.then((headers) {
        return headers['Authorization']?.replaceFirst('Bearer ', '');
      });

      if (_accessToken != null) {
        _tokenExpiry = DateTime.now().add(const Duration(hours: 1));
        await _saveTokenToStorage();
      }
    } catch (e) {
      debugPrint('Token refresh error: $e');
      await signIn();
    }
  }

  Future<void> _saveTokenToStorage() async {
    if (_accessToken != null) {
      await _secureStorage.write(key: 'google_access_token', value: _accessToken);
      await _secureStorage.write(
        key: 'google_token_expiry',
        value: _tokenExpiry?.millisecondsSinceEpoch.toString() ?? '',
      );
    }
  }

  Future<void> _loadTokenFromStorage() async {
    try {
      final token = await _secureStorage.read(key: 'google_access_token');
      final expiryStr = await _secureStorage.read(key: 'google_token_expiry');
      
      if (token != null && expiryStr != null && expiryStr.isNotEmpty) {
        _accessToken = token;
        _tokenExpiry = DateTime.fromMillisecondsSinceEpoch(int.parse(expiryStr));
      }
    } catch (e) {
      debugPrint('Load token error: $e');
    }
  }

  Future<bool> requestOfflineAccess() async {
    try {
      final auth = await _currentUser?.authentication;
      if (auth != null) {
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Offline access error: $e');
      return false;
    }
  }
}

class TokenResponse {
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final String? idToken;

  TokenResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    this.idToken,
  });

  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    return TokenResponse(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      expiresAt: DateTime.now().add(Duration(seconds: json['expires_in'] as int)),
      idToken: json['id_token'] as String?,
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class GoogleAuthState {
  final bool isSignedIn;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final DateTime? lastSync;

  const GoogleAuthState({
    this.isSignedIn = false,
    this.email,
    this.displayName,
    this.photoUrl,
    this.lastSync,
  });

  GoogleAuthState copyWith({
    bool? isSignedIn,
    String? email,
    String? displayName,
    String? photoUrl,
    DateTime? lastSync,
  }) {
    return GoogleAuthState(
      isSignedIn: isSignedIn ?? this.isSignedIn,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      lastSync: lastSync ?? this.lastSync,
    );
  }
}
