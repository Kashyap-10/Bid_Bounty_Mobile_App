import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import 'app.dart';
import 'core/di/service_locator.dart';
import 'core/env/env_config.dart';
import 'core/theme/theme_cubit.dart';

Future<void> main() async {
  EnvConfig.init(EnvConfig.local);
  WidgetsFlutterBinding.ensureInitialized();
  await GyBorderBeam.precache();
  ServiceLocator.init();
  final themeCubit = await ThemeCubit.create();

  runApp(
    FriendsAuctionApp(
      initialRoute: '/splash',
      themeCubit: themeCubit,
    ),
  );
}
