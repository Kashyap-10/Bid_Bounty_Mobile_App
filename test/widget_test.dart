import 'package:flutter_test/flutter_test.dart';
import 'package:friends_auction_app/app.dart';
import 'package:friends_auction_app/core/di/service_locator.dart';
import 'package:friends_auction_app/core/env/env_config.dart';
import 'package:friends_auction_app/core/theme/theme_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Renders login screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    EnvConfig.init(EnvConfig.local);
    ServiceLocator.init();
    final themeCubit = await ThemeCubit.create();

    await tester.pumpWidget(
      FriendsAuctionApp(
        initialRoute: '/login',
        themeCubit: themeCubit,
      ),
    );
    expect(find.text('Sign in to play'), findsOneWidget);
  });
}
