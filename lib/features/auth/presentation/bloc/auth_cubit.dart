import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/storage/app_cache.dart';
import '../../data/models/auth_models.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthState {
  const AuthState({
    this.user,
    this.hasSession = false,
    this.loading = false,
    this.error,
  });

  final UserModel? user;
  final bool hasSession;
  final bool loading;
  final String? error;

  AuthState copyWith({
    UserModel? user,
    bool? hasSession,
    bool? loading,
    String? error,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      hasSession: hasSession ?? this.hasSession,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages authentication, user profile, and persistent user cache.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository repository,
    required AppCache cache,
  })  : _repo = repository,
        _cache = cache,
        super(AuthState(user: cache.readUser()));

  final AuthRepository _repo;
  final AppCache _cache;

  /// Called once on app start: checks session, exposes cached user immediately,
  /// and fetches fresh profile from the API to update the cache.
  Future<bool> bootstrapOnStartup() async {
    final hasSession = await _repo.hasSession();
    if (!hasSession) {
      await _cache.clearAll();
      emit(const AuthState(hasSession: false));
      return false;
    }

    emit(state.copyWith(
      hasSession: true,
      user: state.user ?? _cache.readUser(),
      clearError: true,
    ));

    // Refresh cache on startup without blocking if offline.
    try {
      final freshUser = await _repo.getMe();
      await _cache.writeUser(freshUser);
      emit(state.copyWith(hasSession: true, user: freshUser, clearError: true));
    } catch (_) {
      // Keep cached user when offline.
    }
    return true;
  }

  /// Manual refresh triggered by user gesture.
  Future<void> refreshProfile() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final user = await _repo.getMe();
      await _cache.writeUser(user);
      emit(state.copyWith(
        hasSession: true,
        user: user,
        loading: false,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<OtpRequestResult> requestOtp(String phone) {
    return _repo.requestOtp(phone);
  }

  Future<TokenResponseModel> verifyOtp({
    required String phone,
    required String code,
  }) async {
    final tokenRes = await _repo.verifyOtp(phone: phone, code: code);
    await _cache.writeUser(tokenRes.user);
    emit(AuthState(hasSession: true, user: tokenRes.user));
    return tokenRes;
  }

  Future<UserModel> updateProfile(String name) async {
    final updated = await _repo.updateProfile(name: name);
    await _cache.writeUser(updated);
    emit(state.copyWith(hasSession: true, user: updated, clearError: true));
    return updated;
  }

  Future<void> logout() async {
    try {
      await _repo.logout();
    } finally {
      await _cache.clearAll();
      emit(const AuthState(hasSession: false));
    }
  }

  Future<void> deleteAccount() async {
    try {
      await _repo.deleteAccount();
    } finally {
      await _cache.clearAll();
      emit(const AuthState(hasSession: false));
    }
  }
}
