import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import 'app.dart';
import 'core/di/service_locator.dart';
import 'core/env/env_config.dart';
import 'core/storage/app_cache.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/rooms/presentation/bloc/rooms_cubit.dart';
import 'features/tournaments/presentation/bloc/tournaments_cubit.dart';
import 'firebase_options.dart';

Future<void> main() async {
  EnvConfig.init(EnvConfig.local);
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await GyBorderBeam.precache();
  ServiceLocator.init();

  final cache = await AppCache.create();
  final themeCubit = await ThemeCubit.create();
  final authCubit = AuthCubit(
    repository: ServiceLocator.authRepository,
    cache: cache,
  );
  final roomsCubit = RoomsCubit(
    repository: ServiceLocator.roomRepository,
    cache: cache,
  );
  final tournamentsCubit = TournamentsCubit(
    repository: ServiceLocator.tournamentRepository,
    cache: cache,
  );

  // Ensure forced logout from AuthInterceptor's 401 refresh failure clears all cached state.
  ServiceLocator.onForceLogout = () {
    cache.clearAll();
    roomsCubit.clear();
    tournamentsCubit.clear();
  };

  runApp(
    FriendsAuctionApp(
      initialRoute: '/splash',
      themeCubit: themeCubit,
      authCubit: authCubit,
      roomsCubit: roomsCubit,
      tournamentsCubit: tournamentsCubit,
    ),
  );
}
