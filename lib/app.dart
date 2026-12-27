import 'package:flutter/material.dart';
import 'core/di/service_locator.dart';
import 'features/auth/presentation/screens/otp_login_screen.dart';
import 'features/auth/presentation/screens/profile_screen.dart';
import 'features/auth/presentation/screens/settings_screen.dart';
import 'features/rooms/presentation/screens/create_room_screen.dart';
import 'features/rooms/presentation/screens/home_screen.dart';
import 'features/rooms/presentation/screens/join_room_screen.dart';
import 'features/rooms/presentation/screens/leaderboard_screen.dart';
import 'features/rooms/presentation/screens/live_auction_screen.dart';
import 'features/rooms/presentation/screens/lobby_screen.dart';
import 'features/rooms/presentation/screens/squads_screen.dart';

class FriendsAuctionApp extends StatelessWidget {
  const FriendsAuctionApp({super.key, this.initialRoute = '/login'});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Friends Auction',
      navigatorKey: ServiceLocator.navigatorKey,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      initialRoute: initialRoute,
      debugShowCheckedModeBanner: false,
      routes: {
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
    );
  }
}
