import 'package:flutter/material.dart';
import 'app.dart';
import 'core/di/service_locator.dart';
import 'core/env/env_config.dart';

Future<void> main() async {
  EnvConfig.init(EnvConfig.local);
  WidgetsFlutterBinding.ensureInitialized();
  ServiceLocator.init();

  final hasSession = await ServiceLocator.authRepository.hasSession();
  runApp(
    FriendsAuctionApp(
      initialRoute: hasSession ? '/home' : '/login',
    ),
  );
}
