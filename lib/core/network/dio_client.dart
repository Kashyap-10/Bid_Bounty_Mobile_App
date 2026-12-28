import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../env/env_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';

/// Centralized Dio HTTP client configured from [EnvConfig].
class DioClient {
  DioClient({
    required EnvConfig envConfig,
    required TokenStorage tokenStorage,
    void Function()? onSessionExpired,
  }) : _dio = _buildDio(envConfig.apiBaseUrl, isNgrok: envConfig.isNgrok) {
    final refreshDio =
        _buildDio(envConfig.apiBaseUrl, isNgrok: envConfig.isNgrok);

    _authInterceptor = AuthInterceptor(
      dio: _dio,
      refreshDio: refreshDio,
      tokenStorage: tokenStorage,
      onSessionExpired: onSessionExpired,
    );
    _dio.interceptors.add(_authInterceptor);

    if (envConfig.enableHttpLogs) {
      _dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          requestHeader: false,
          responseHeader: false,
          logPrint: (obj) => debugPrint('[DIO] $obj'),
        ),
      );
    }
  }

  final Dio _dio;
  late final AuthInterceptor _authInterceptor;

  Dio get raw => _dio;

  /// Refreshes the JWT access token using the same single-flight mutex as
  /// REST 401 handling (used by WebSocket `AUTH_FAILED` auto-reconnect).
  Future<String?> refreshAccessToken() => _authInterceptor.refreshAccessToken();

  static Dio _buildDio(String baseUrl, {bool isNgrok = false}) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          if (isNgrok) 'ngrok-skip-browser-warning': 'true',
        },
      ),
    );
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
