import 'package:flutter_test/flutter_test.dart';
import 'package:friends_auction_app/app.dart';
import 'package:friends_auction_app/core/di/service_locator.dart';
import 'package:friends_auction_app/core/env/env_config.dart';
import 'package:friends_auction_app/core/storage/app_cache.dart';
import 'package:friends_auction_app/core/theme/theme_cubit.dart';
import 'package:friends_auction_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:friends_auction_app/features/rooms/presentation/bloc/rooms_cubit.dart';
import 'package:friends_auction_app/features/tournaments/presentation/bloc/tournaments_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Renders login screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    EnvConfig.init(EnvConfig.local);
    ServiceLocator.init();
    final cache = await AppCache.create();
    final themeCubit = await ThemeCubit.create();

    await tester.pumpWidget(
      FriendsAuctionApp(
        initialRoute: '/login',
        themeCubit: themeCubit,
        authCubit: AuthCubit(
          repository: ServiceLocator.authRepository,
          cache: cache,
        ),
        roomsCubit: RoomsCubit(
          repository: ServiceLocator.roomRepository,
          cache: cache,
        ),
        tournamentsCubit: TournamentsCubit(
          repository: ServiceLocator.tournamentRepository,
          cache: cache,
        ),
      ),
    );
    expect(find.text('Sign in to play'), findsOneWidget);
  });
}
