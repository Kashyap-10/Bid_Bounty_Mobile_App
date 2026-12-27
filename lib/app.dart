import 'package:flutter/material.dart' as flutter_material;
import 'package:graveyard/graveyard.dart';
import 'package:material_ui/material_ui.dart';
import 'core/di/service_locator.dart';
import 'core/theme/bid_bounty_theme.dart';
import 'features/auth/presentation/screens/onboarding_screen.dart';
import 'features/auth/presentation/screens/otp_login_screen.dart';
import 'features/auth/presentation/screens/profile_screen.dart';
import 'features/auth/presentation/screens/settings_screen.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/rooms/presentation/screens/create_room_screen.dart';
import 'features/rooms/presentation/screens/home_screen.dart';
import 'features/rooms/presentation/screens/join_room_screen.dart';
import 'features/rooms/presentation/screens/leaderboard_screen.dart';
import 'features/rooms/presentation/screens/live_auction_screen.dart';
import 'features/rooms/presentation/screens/lobby_screen.dart';
import 'features/rooms/presentation/screens/squads_screen.dart';

class FriendsAuctionApp extends StatelessWidget {
  const FriendsAuctionApp({super.key, this.initialRoute = '/splash'});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    final gyTheme = BidBountyTheme.gyTheme();
    return GyTheme(
      data: gyTheme,
      child: MaterialApp(
        title: 'Bid Bounty',
        debugShowCheckedModeBanner: false,
        navigatorKey: ServiceLocator.navigatorKey,
        theme: gyTheme.toThemeData(),
        localizationsDelegates: const [
          flutter_material.DefaultMaterialLocalizations.delegate,
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        initialRoute: initialRoute,
        builder: (context, child) {
          return Material(
            color: BidBountyTheme.canvas,
            child: child ?? const SizedBox.shrink(),
          );
        },
        routes: {
          '/splash': (_) => const SplashScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/login': (_) => const OtpLoginScreen(),
          '/profile': (_) => const ProfileScreen(),
          '/home': (_) => const HomeScreen(),
          '/create-room': (_) => const CreateRoomScreen(),
          '/join-room': (_) => const JoinRoomScreen(),
          '/lobby': (_) => const LobbyScreen(),
          '/auction': (_) => const LiveAuctionScreen(),
          '/squads': (_) => const SquadsScreen(),
          '/leaderboard': (_) => const LeaderboardScreen(),
          '/settings': (_) => const SettingsScreen(),
        },
      ),
    );
  }
}
