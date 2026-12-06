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

  Future<void> syncCurrentSession() async {
    final user = await _service.verifyCurrentUserWithServer();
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
      final profile = await _service.fetchUserProfile(user.id);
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
        req = await _service.fetchMyRegistrationRequest(user.id);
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
        errorMessage: e.toString(),
      );
    }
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
      final response = await _service.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user != null) {
        await syncCurrentSession();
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
        errorMessage: e.toString(),
      );
      return false;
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
