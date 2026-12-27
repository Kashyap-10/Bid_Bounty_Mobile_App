import '../../../../core/storage/token_storage.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/auth_models.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required TokenStorage tokenStorage,
  })  : _remote = remoteDataSource,
        _tokenStorage = tokenStorage;

  final AuthRemoteDataSource _remote;
  final TokenStorage _tokenStorage;

  @override
  Future<OtpRequestResult> requestOtp(String phone) {
    return _remote.requestOtp(phone.trim());
  }

  @override
  Future<TokenResponseModel> verifyOtp({
    required String phone,
    required String code,
  }) async {
    final result = await _remote.verifyOtp(
      phone: phone.trim(),
      code: code.trim(),
    );
    await _tokenStorage.saveTokens(
      accessToken: result.accessToken,
      refreshToken: result.refreshToken,
    );
    return result;
  }

  @override
  Future<void> logout() async {
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _remote.logout(refreshToken);
      }
    } finally {
      await _tokenStorage.clear();
    }
  }

  @override
  Future<UserModel> getMe() => _remote.getMe();

  @override
  Future<UserModel> updateProfile({required String name}) {
    return _remote.updateProfile(name: name.trim());
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _remote.deleteAccount();
    } finally {
      await _tokenStorage.clear();
    }
  }

  @override
  Future<void> registerDeviceToken({required String token, String? platform}) {
    return _remote.registerDeviceToken(token: token, platform: platform);
  }

  @override
  Future<void> removeDeviceToken(String token) {
    return _remote.removeDeviceToken(token);
  }

  @override
  Future<bool> hasSession() => _tokenStorage.hasSession();

  @override
  Future<String?> getAccessToken() => _tokenStorage.getAccessToken();
}
