import '../../data/models/auth_models.dart';

abstract class AuthRepository {
  Future<OtpRequestResult> requestOtp(String phone);
  Future<TokenResponseModel> verifyOtp({
    required String phone,
    required String code,
  });
  Future<void> logout();
  Future<UserModel> getMe();
  Future<UserModel> updateProfile({required String name});
  Future<void> deleteAccount();
  Future<void> registerDeviceToken({required String token, String? platform});
  Future<void> removeDeviceToken(String token);
  Future<bool> hasSession();
  Future<String?> getAccessToken();
}
