import 'package:flutter/foundation.dart';

/// App-wide API environment. Select one in [main] with `EnvConfig.init(EnvConfig.local)`.
enum EnvConfig {
  /// Localhost / emulator host used during development.
  local('https://unregulatory-wilhelmina-optometrical.ngrok-free.dev'),

  /// Development API.
  dev('https://api.dev.example.com'),

  /// Staging / preprod API.
  preprod('https://api.preprod.example.com'),

  /// Production API.
  prod('https://api.example.com');

  const EnvConfig(this.origin);

  /// Host only, with no trailing slash or `/api/v1` suffix.
  final String origin;

  static EnvConfig? _current;

  static EnvConfig get current {
    final env = _current;
    if (env == null) {
      throw StateError(
        'Call EnvConfig.init(EnvConfig.local) in main() before ServiceLocator.init().',
      );
    }
    return env;
  }

  static void init(EnvConfig env) {
    _current = env;
  }

  bool get isLocal => this == EnvConfig.local;
  bool get isDev => this == EnvConfig.dev;
  bool get isPreprod => this == EnvConfig.preprod;
  bool get isProd => this == EnvConfig.prod;
  bool get enableHttpLogs => !isProd && kDebugMode;

  /// Base HTTP URL passed to Dio.
  String get apiBaseUrl {
    final isLoopback = origin.contains('localhost') || origin.contains('127.0.0.1');
    final resolved = (this == EnvConfig.local &&
            isLoopback &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android)
        ? origin
            .replaceFirst('localhost', '10.0.2.2')
            .replaceFirst('127.0.0.1', '10.0.2.2')
        : origin;
    return resolved.endsWith('/')
        ? resolved.substring(0, resolved.length - 1)
        : resolved;
  }

  /// True when pointing at an ngrok tunnel host.
  bool get isNgrok => origin.contains('ngrok');

  /// Base WebSocket URL derived from [apiBaseUrl].
  String get wsBaseUrl {
    final host = apiBaseUrl;
    if (host.startsWith('https://')) {
      return host.replaceFirst('https://', 'wss://');
    }
    if (host.startsWith('http://')) {
      return host.replaceFirst('http://', 'ws://');
    }
    return host;
  }

  /// Build a full WebSocket URL for `/ws/rooms/{roomId}`.
  Uri roomWebSocketUri(int roomId) {
    return Uri.parse('$wsBaseUrl/ws/rooms/$roomId');
  }

  static String get baseUrl => current.apiBaseUrl;
}
