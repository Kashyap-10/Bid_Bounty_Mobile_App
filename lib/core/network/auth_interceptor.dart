import 'dart:async';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../storage/token_storage.dart';
import 'api_endpoints.dart';

/// Attaches `Authorization: Bearer <token>` and `X-Request-Id` headers,
/// and performs single-flight refresh token rotation on `401` responses.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.tokenStorage,
    required this.refreshDio,
    this.onSessionExpired,
  });

  final Dio dio;
  final Dio refreshDio;
  final TokenStorage tokenStorage;
  final void Function()? onSessionExpired;

  final _uuid = const Uuid();
  Completer<String?>? _refreshCompleter;

  static const _skipAuthPaths = <String>{
    ApiEndpoints.requestOtp,
    ApiEndpoints.verifyOtp,
    ApiEndpoints.refreshToken,
    ApiEndpoints.logout,
    ApiEndpoints.health,
  };

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers.putIfAbsent('X-Request-Id', () => _uuid.v4());

    final requiresAuth = options.extra['skipAuth'] != true &&
        !_skipAuthPaths.contains(options.path);

    if (requiresAuth) {
      final token = await tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestOptions = err.requestOptions;
    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = requestOptions.extra['retriedAfterRefresh'] == true;
    final isAuthEndpoint = _skipAuthPaths.contains(requestOptions.path);

    if (!isUnauthorized || alreadyRetried || isAuthEndpoint) {
      return handler.next(err);
    }

    final newAccessToken = await refreshAccessToken();
    if (newAccessToken == null || newAccessToken.isEmpty) {
      await tokenStorage.clear();
      onSessionExpired?.call();
      return handler.next(err);
    }

    try {
      final retryOptions = requestOptions.copyWith(
        headers: {
          ...requestOptions.headers,
          'Authorization': 'Bearer $newAccessToken',
        },
        extra: {
          ...requestOptions.extra,
          'retriedAfterRefresh': true,
        },
      );
      final response = await dio.fetch<dynamic>(retryOptions);
      return handler.resolve(response);
    } on DioException catch (retryErr) {
      return handler.next(retryErr);
    }
  }

  /// Single-flight `/api/v1/auth/refresh` rotation shared by REST 401s and
  /// WebSocket `AUTH_FAILED` reconnects so concurrent refreshes never race.
  Future<String?> refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        completer.complete(null);
        return null;
      }

      final response = await refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
        options: Options(extra: {'skipAuth': true}),
      );

      final data = response.data;
      final access = data?['accessToken']?.toString();
      final rotatedRefresh = data?['refreshToken']?.toString();

      if (access == null || rotatedRefresh == null) {
        completer.complete(null);
        return null;
      }

      await tokenStorage.saveTokens(
        accessToken: access,
        refreshToken: rotatedRefresh,
      );
      completer.complete(access);
      return access;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}
