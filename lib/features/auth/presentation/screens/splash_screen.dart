import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final hasSession = await ServiceLocator.authRepository.hasSession();
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      hasSession ? '/home' : '/onboarding',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BidBountyTheme.canvas,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
            const Spacer(),
            const BrandLogoMark(size: 76),
            const SizedBox(height: 20),
            const Text(
              'Bid Bounty',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: BidBountyTheme.ink,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Bid live. Build your XI. Beat your friends.',
              style: TextStyle(
                fontSize: 14,
                color: BidBountyTheme.inkSecondary,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: BidBountyTheme.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: BidBountyTheme.hairline),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 8,
                    height: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: BidBountyTheme.emerald,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Checking session...',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: BidBountyTheme.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/onboarding'),
              child: const Text(
                'Continue to Onboarding',
                style: TextStyle(
                  fontSize: 12.5,
                  color: BidBountyTheme.emerald,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          ),
        ),
      ),
    );
  }
}
