import 'package:dio/dio.dart';

/// Represents a field-level validation error returned by the backend.
class FieldError {
  const FieldError({required this.field, required this.message});

  final String field;
  final String message;

  factory FieldError.fromJson(Map<String, dynamic> json) {
    return FieldError(
      field: json['field']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
    );
  }
}

/// Typed exception parsed from RFC 7807 `application/problem+json` responses.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.title,
    this.instance,
    this.retryAfterSeconds,
    this.errors = const [],
  });

  final String message;
  final int? statusCode;
  final String? code;
  final String? title;
  final String? instance;
  final int? retryAfterSeconds;
  final List<FieldError> errors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isRateLimited => statusCode == 429;

  factory ApiException.fromDioException(DioException error) {
    final response = error.response;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final rawErrors = data['errors'];
      final fieldErrors = rawErrors is List
          ? rawErrors
              .whereType<Map<String, dynamic>>()
              .map(FieldError.fromJson)
              .toList()
          : const <FieldError>[];

      return ApiException(
        message: data['detail']?.toString() ??
            data['message']?.toString() ??
            data['title']?.toString() ??
            'Request failed (${response?.statusCode ?? 'unknown'})',
        statusCode: (data['status'] as num?)?.toInt() ?? response?.statusCode,
        code: data['code']?.toString(),
        title: data['title']?.toString(),
        instance: data['instance']?.toString(),
        retryAfterSeconds: (data['retryAfterSeconds'] as num?)?.toInt(),
        errors: fieldErrors,
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          message: 'Request timed out. Please check your connection.',
          code: 'TIMEOUT',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message: 'Unable to reach server. Please check your internet connection.',
          code: 'NETWORK_ERROR',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'Request was cancelled.',
          code: 'CANCELLED',
        );
      default:
        return ApiException(
          message: error.message ?? 'Unexpected network error.',
          statusCode: response?.statusCode,
          code: 'UNKNOWN_ERROR',
        );
    }
  }

  @override
  String toString() => message;
}
