import 'package:flutter/material.dart';
import 'screens/create_room_screen.dart';
import 'screens/home_screen.dart';
import 'screens/join_room_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/live_auction_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/otp_login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/squads_screen.dart';

void main() {
  runApp(const FriendsAuctionApp());
}

class FriendsAuctionApp extends StatelessWidget {
  const FriendsAuctionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Friends Auction',
      theme: ThemeData(
        colorSchemeSeed: Colors.skyBlue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      initialRoute: '/login',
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
