import 'package:dio/dio.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/auth_models.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final DioClient _client;

  Future<OtpRequestResult> requestOtp(String phone) async {
    final res = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.requestOtp,
      data: {'phone': phone},
      options: Options(extra: {'skipAuth': true}),
    );
    return OtpRequestResult.fromJson(res.data ?? const {});
  }

  Future<TokenResponseModel> verifyOtp({
    required String phone,
    required String code,
  }) async {
    final res = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.verifyOtp,
      data: {'phone': phone, 'code': code},
      options: Options(extra: {'skipAuth': true}),
    );
    return TokenResponseModel.fromJson(res.data ?? const {});
  }

  Future<TokenResponseModel> refreshTokens(String refreshToken) async {
    final res = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.refreshToken,
      data: {'refreshToken': refreshToken},
      options: Options(extra: {'skipAuth': true}),
    );
    return TokenResponseModel.fromJson(res.data ?? const {});
  }

  Future<void> logout(String refreshToken) async {
    await _client.post<void>(
      ApiEndpoints.logout,
      data: {'refreshToken': refreshToken},
      options: Options(extra: {'skipAuth': true}),
    );
  }

  Future<UserModel> getMe() async {
    final res = await _client.get<Map<String, dynamic>>(ApiEndpoints.me);
    return UserModel.fromJson(res.data ?? const {});
  }

  Future<UserModel> updateProfile({required String name}) async {
    final res = await _client.patch<Map<String, dynamic>>(
      ApiEndpoints.me,
      data: {'name': name},
    );
    return UserModel.fromJson(res.data ?? const {});
  }

  Future<void> deleteAccount() async {
    await _client.delete<void>(ApiEndpoints.me);
  }

  Future<void> registerDeviceToken({
    required String token,
    String? platform,
  }) async {
    await _client.post<void>(
      ApiEndpoints.meDevices,
      data: {
        'token': token,
        if (platform != null) 'platform': platform,
      },
    );
  }

  Future<void> removeDeviceToken(String token) async {
    await _client.delete<void>(
      ApiEndpoints.meDevices,
      queryParameters: {'token': token},
    );
  }
}
