import 'package:flutter_test/flutter_test.dart';
import 'package:friends_auction_app/app.dart';
import 'package:friends_auction_app/core/di/service_locator.dart';
import 'package:friends_auction_app/core/env/env_config.dart';

void main() {
  testWidgets('Renders login screen by default', (WidgetTester tester) async {
    EnvConfig.init(EnvConfig.local);
    ServiceLocator.init();

    await tester.pumpWidget(const FriendsAuctionApp(initialRoute: '/login'));
    expect(find.text('Phone OTP Login'), findsOneWidget);
  });
}
