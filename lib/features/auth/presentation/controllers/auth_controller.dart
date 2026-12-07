import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import '../../../../core/models/registration_request_model.dart';
import '../../../../core/models/user_profile_model.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/services/supabase_service.dart';

final supabaseServiceProvider = Provider<SupabaseService>((ref) => SupabaseService());

class AuthState {
  final bool isLoading;
  final bool hasAuthSession;
  final String? authUserId;
  final String? authEmail;
  final String? authDisplayName;
  final UserProfile? userProfile;
  final RegistrationRequest? registrationRequest;
  final String? errorMessage;

  const AuthState({
    this.isLoading = false,
    this.hasAuthSession = false,
    this.authUserId,
    this.authEmail,
    this.authDisplayName,
    this.userProfile,
    this.registrationRequest,
    this.errorMessage,
  });

  bool get isAuthenticated => userProfile != null;
  bool get needsRegistration => hasAuthSession && userProfile == null;
  UserRole? get role => userProfile?.role;
}

class AuthController extends StateNotifier<AuthState> {
  final SupabaseService _service;
  StreamSubscription<dynamic>? _authSub;
  bool _isExplicitLoginRunning = false;
  Future<void>? _activeSync;

  AuthController(this._service) : super(const AuthState()) {
    _listenToAuthChanges();
    checkInitialSession();
  }

  void _listenToAuthChanges() {
    final stream = _service.onAuthStateChange;
    if (stream == null) return;
    _authSub = stream.listen((authState) {
      final event = authState.event;
      if (event == AuthChangeEvent.signedIn ||
          event == AuthChangeEvent.tokenRefreshed) {
        if (_isExplicitLoginRunning) return;
        syncCurrentSession();
      } else if (event == AuthChangeEvent.signedOut) {
        state = const AuthState();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> checkInitialSession() async {
    await syncCurrentSession();
  }

  Future<void> syncCurrentSession({User? knownUser}) {
    if (_activeSync != null && knownUser == null) {
      return _activeSync!;
    }
    final future = _runSyncCurrentSession(knownUser: knownUser);
    _activeSync = future;
    future.whenComplete(() {
      if (identical(_activeSync, future)) {
        _activeSync = null;
      }
    });
    return future;
  }

  Future<void> _runSyncCurrentSession({User? knownUser}) async {
    final user = knownUser ?? await _service.verifyCurrentUserWithServer();
    if (user == null) {
      state = const AuthState();
      return;
    }

    state = AuthState(
      isLoading: true,
      hasAuthSession: true,
      authUserId: user.id,
      authEmail: user.email,
      authDisplayName: _extractDisplayName(user),
      userProfile: state.userProfile,
      registrationRequest: state.registrationRequest,
    );

    try {
      final profile = await _service
          .fetchUserProfile(user.id)
          .timeout(const Duration(seconds: 12));
      if (profile != null) {
        state = AuthState(
          isLoading: false,
          hasAuthSession: true,
          authUserId: user.id,
          authEmail: user.email,
          authDisplayName: _extractDisplayName(user),
          userProfile: profile,
        );
        return;
      }

      RegistrationRequest? req;
      try {
        req = await _service
            .fetchMyRegistrationRequest(user.id)
            .timeout(const Duration(seconds: 10));
      } catch (_) {}

      state = AuthState(
        isLoading: false,
        hasAuthSession: true,
        authUserId: user.id,
        authEmail: user.email,
        authDisplayName: _extractDisplayName(user),
        registrationRequest: req,
      );
    } catch (e) {
      state = AuthState(
        isLoading: false,
        hasAuthSession: true,
        authUserId: user.id,
        authEmail: user.email,
        authDisplayName: _extractDisplayName(user),
        errorMessage: _formatAuthError(e),
      );
    }
  }

  String _formatAuthError(Object e) {
    if (e is TimeoutException) {
      return 'Koneksi ke server timeout. Pastikan internet/Wi-Fi atau data seluler aktif, lalu coba matikan Private DNS / VPN jika akses Supabase terblokir.';
    }
    if (e is AuthException) {
      final msg = e.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return 'Email atau kata sandi salah.';
      }
      if (msg.contains('socketexception') || msg.contains('failed host lookup')) {
        return 'Tidak dapat menghubungi server Supabase. Periksa koneksi internet atau matikan Private DNS di HP.';
      }
      return e.message;
    }
    final raw = e.toString();
    if (raw.contains('SocketException') || raw.contains('ClientException')) {
      return 'Gagal terhubung ke server Supabase. Periksa Wi-Fi/data seluler atau Private DNS di HP Anda.';
    }
    return raw;
  }

  String? _extractDisplayName(User user) {
    final meta = user.userMetadata;
    if (meta == null) return null;
    final fullName = meta['full_name'] ?? meta['name'];
    if (fullName is String && fullName.trim().isNotEmpty) {
      return fullName.trim();
    }
    return null;
  }

  Future<bool> login(String email, String password) async {
    _isExplicitLoginRunning = true;
    state = AuthState(
      isLoading: true,
      hasAuthSession: state.hasAuthSession,
      authUserId: state.authUserId,
      authEmail: state.authEmail,
      authDisplayName: state.authDisplayName,
      userProfile: state.userProfile,
      registrationRequest: state.registrationRequest,
    );

    try {
      final response = await _service
          .signInWithPassword(
            email: email,
            password: password,
          )
          .timeout(const Duration(seconds: 12));
      final user = response.user;
      if (user != null) {
        await syncCurrentSession(knownUser: user);
        return state.isAuthenticated;
      }
      state = const AuthState(
        isLoading: false,
        errorMessage: 'User tidak ditemukan',
      );
      return false;
    } catch (e) {
      state = AuthState(
        isLoading: false,
        errorMessage: _formatAuthError(e),
      );
      return false;
    } finally {
      _isExplicitLoginRunning = false;
    }
  }

  Future<bool> loginWithGoogle() async {
    state = AuthState(
      isLoading: true,
      hasAuthSession: state.hasAuthSession,
      authUserId: state.authUserId,
      authEmail: state.authEmail,
      authDisplayName: state.authDisplayName,
      userProfile: state.userProfile,
      registrationRequest: state.registrationRequest,
    );

    try {
      final started = await _service.signInWithGoogle();
      if (!started) {
        state = const AuthState(
          isLoading: false,
          errorMessage: 'Gagal membuka halaman login Google.',
        );
        return false;
      }
      // On browser/external OAuth flow, session completes via onAuthStateChange.
      // Keep loading false so UI doesn't stay stuck if user cancels the browser tab.
      state = AuthState(
        isLoading: false,
        hasAuthSession: state.hasAuthSession,
        authUserId: state.authUserId,
        authEmail: state.authEmail,
        authDisplayName: state.authDisplayName,
        userProfile: state.userProfile,
        registrationRequest: state.registrationRequest,
      );
      return true;
    } catch (e) {
      state = AuthState(
        isLoading: false,
        errorMessage: 'Google Login gagal: $e',
      );
      return false;
    }
  }

  Future<bool> submitGoogleRegistration({
    required UserRole requestedRole,
    required String fullName,
    required String identifierNumber,
    String? phoneNumber,
    String? universityName,
    String? faculty,
    String? studyProgram,
    String? academicYear,
    String? department,
    required Uint8List cardImageBytes,
    required String cardImageExtension,
  }) async {
    final user = _service.currentUser;
    if (user == null) {
      state = const AuthState(
        isLoading: false,
        errorMessage: 'Sesi Google berakhir. Silakan masuk ulang.',
      );
      return false;
    }

    state = AuthState(
      isLoading: true,
      hasAuthSession: true,
      authUserId: user.id,
      authEmail: user.email,
      authDisplayName: state.authDisplayName,
      registrationRequest: state.registrationRequest,
    );

    try {
      final imagePath = await _service.uploadVerificationCard(
        userId: user.id,
        bytes: cardImageBytes,
        fileExtension: cardImageExtension,
      );

      final request = await _service.submitRegistrationRequest(
        userId: user.id,
        email: user.email ?? '',
        requestedRole: requestedRole,
        fullName: fullName,
        identifierNumber: identifierNumber,
        phoneNumber: phoneNumber,
        universityName: universityName,
        faculty: faculty,
        studyProgram: studyProgram,
        academicYear: academicYear,
        department: department,
        cardImagePath: imagePath,
      );

      state = AuthState(
        isLoading: false,
        hasAuthSession: true,
        authUserId: user.id,
        authEmail: user.email,
        authDisplayName: state.authDisplayName,
        registrationRequest: request,
      );
      return true;
    } catch (e) {
      state = AuthState(
        isLoading: false,
        hasAuthSession: true,
        authUserId: user.id,
        authEmail: user.email,
        authDisplayName: state.authDisplayName,
        registrationRequest: state.registrationRequest,
        errorMessage: 'Gagal mengirim pengajuan verifikasi: $e',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _service.signOut();
    state = const AuthState();
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  final service = ref.watch(supabaseServiceProvider);
  return AuthController(service);
});
