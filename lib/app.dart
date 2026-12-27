import 'package:flutter/material.dart' as flutter_material;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graveyard/graveyard.dart';
import 'package:material_ui/material_ui.dart';
import 'core/di/service_locator.dart';
import 'core/theme/app_color_tokens.dart';
import 'core/theme/bid_bounty_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/auth/presentation/screens/onboarding_screen.dart';
import 'features/auth/presentation/screens/otp_login_screen.dart';
import 'features/auth/presentation/screens/profile_screen.dart';
import 'features/auth/presentation/screens/settings_screen.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/rooms/presentation/bloc/rooms_cubit.dart';
import 'features/rooms/presentation/screens/create_room_screen.dart';
import 'features/rooms/presentation/screens/home_screen.dart';
import 'features/rooms/presentation/screens/join_room_screen.dart';
import 'features/rooms/presentation/screens/leaderboard_screen.dart';
import 'features/rooms/presentation/screens/live_auction_screen.dart';
import 'features/rooms/presentation/screens/lobby_screen.dart';
import 'features/rooms/presentation/screens/squads_screen.dart';
import 'features/tournaments/presentation/bloc/tournaments_cubit.dart';

class FriendsAuctionApp extends StatefulWidget {
  const FriendsAuctionApp({
    super.key,
    required this.themeCubit,
    required this.authCubit,
    required this.roomsCubit,
    required this.tournamentsCubit,
    this.initialRoute = '/splash',
  });

  final ThemeCubit themeCubit;
  final AuthCubit authCubit;
  final RoomsCubit roomsCubit;
  final TournamentsCubit tournamentsCubit;
  final String initialRoute;

  @override
  State<FriendsAuctionApp> createState() => _FriendsAuctionAppState();
}

class _FriendsAuctionAppState extends State<FriendsAuctionApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangePlatformBrightness() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: widget.themeCubit),
        BlocProvider<AuthCubit>.value(value: widget.authCubit),
        BlocProvider<RoomsCubit>.value(value: widget.roomsCubit),
        BlocProvider<TournamentsCubit>.value(value: widget.tournamentsCubit),
      ],
      child: BlocBuilder<ThemeCubit, flutter_material.ThemeMode>(
        builder: (context, themeMode) {
          final platformBrightness =
              WidgetsBinding.instance.platformDispatcher.platformBrightness;
          final effectiveDark = themeMode == flutter_material.ThemeMode.dark ||
              (themeMode == flutter_material.ThemeMode.system &&
                  platformBrightness == Brightness.dark);
          final tokens =
              effectiveDark ? AppColorTokens.dark : AppColorTokens.light;
          final gyTheme = BidBountyTheme.gyThemeFor(tokens);

          SystemChrome.setSystemUIOverlayStyle(
            BidBountyTheme.overlayStyleFor(tokens),
          );

          return GyTheme(
            data: gyTheme,
            child: MaterialApp(
              title: 'Bid Bounty',
              debugShowCheckedModeBanner: false,
              navigatorKey: ServiceLocator.navigatorKey,
              theme: gyTheme.toThemeData(),
              themeMode: switch (themeMode) {
                flutter_material.ThemeMode.light => ThemeMode.light,
                flutter_material.ThemeMode.dark => ThemeMode.dark,
                flutter_material.ThemeMode.system => ThemeMode.system,
              },
              localizationsDelegates: const [
                flutter_material.DefaultMaterialLocalizations.delegate,
                DefaultMaterialLocalizations.delegate,
                DefaultWidgetsLocalizations.delegate,
              ],
              initialRoute: widget.initialRoute,
              builder: (context, child) {
                return Material(
                  color: tokens.background,
                  child: flutter_material.Theme(
                    data: BidBountyTheme.materialThemeFor(tokens),
                    child: child ?? const SizedBox.shrink(),
                  ),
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
        },
      ),
    );
  }
}
