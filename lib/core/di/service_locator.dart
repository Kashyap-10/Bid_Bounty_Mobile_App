import 'package:flutter/material.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/rooms/data/datasources/room_remote_datasource.dart';
import '../../features/rooms/data/repositories/room_repository_impl.dart';
import '../../features/rooms/domain/repositories/room_repository.dart';
import '../../features/tournaments/data/datasources/tournament_remote_datasource.dart';
import '../../features/tournaments/data/repositories/tournament_repository_impl.dart';
import '../../features/tournaments/domain/repositories/tournament_repository.dart';
import '../env/env_config.dart';
import '../network/dio_client.dart';
import '../network/ws_client.dart';
import '../storage/token_storage.dart';

/// Lightweight centralized dependency locator for the app.
class ServiceLocator {
  ServiceLocator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static late final EnvConfig env;
  static late final TokenStorage tokenStorage;
  static late final DioClient dioClient;
  static late final AuthRepository authRepository;
  static late final TournamentRepository tournamentRepository;
  static late final RoomRepository roomRepository;

  /// Optional hook registered by the app shell to wipe caches/cubits on forced 401 logout.
  static VoidCallback? onForceLogout;

  static bool _initialized = false;

  static void init() {
    if (_initialized) return;

    env = EnvConfig.current;
    tokenStorage = TokenStorage();
    dioClient = DioClient(
      envConfig: env,
      tokenStorage: tokenStorage,
      onSessionExpired: () {
        onForceLogout?.call();
        navigatorKey.currentState
            ?.pushNamedAndRemoveUntil('/login', (_) => false);
      },
    );

    authRepository = AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSource(dioClient),
      tokenStorage: tokenStorage,
    );
    tournamentRepository = TournamentRepositoryImpl(
      TournamentRemoteDataSource(dioClient),
    );
    roomRepository = RoomRepositoryImpl(
      RoomRemoteDataSource(dioClient),
    );

    _initialized = true;
  }

  /// Creates a fresh WebSocket client scoped to a screen (lobby / live auction),
  /// pre-wired with silent token refresh on `AUTH_FAILED`.
  static AuctionWsClient createAuctionWsClient() {
    return AuctionWsClient(
      envConfig: env,
      onRefreshToken: dioClient.refreshAccessToken,
      onSessionExpired: () {
        tokenStorage.clear();
        onForceLogout?.call();
        navigatorKey.currentState
            ?.pushNamedAndRemoveUntil('/login', (_) => false);
      },
    );
  }
}
