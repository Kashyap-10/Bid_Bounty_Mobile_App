import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await ServiceLocator.authRepository.logout();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/onboarding', (_) => false);
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    await ServiceLocator.authRepository.deleteAccount();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/onboarding', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final env = ServiceLocator.env;
    return Scaffold(
      backgroundColor: BidBountyTheme.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            Row(
              children: [
                GyIconButton(
                  icon: FlowbiteOutlineIcons.arrow_left,
                  shape: GyIconButtonShape.circle,
                  variant: GyIconButtonVariant.outlined,
                  size: GyIconButtonSize.sm,
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: BidBountyTheme.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GyListGroup(
              children: [
                GyListTile(
                  leading: const Icon(FlowbiteOutlineIcons.user_circle),
                  title: 'Edit Profile',
                  subtitle: 'Update your display name',
                  onTap: () => Navigator.pushNamed(context, '/profile'),
                ),
                GyListTile(
                  leading: const Icon(FlowbiteOutlineIcons.globe),
                  title: 'Environment',
                  subtitle: '${env.name.toUpperCase()} • ${env.apiBaseUrl}',
                ),
              ],
            ),
            const SizedBox(height: 16),
            GyListGroup(
              children: [
                GyListTile(
                  leading: const Icon(FlowbiteOutlineIcons.arrow_right_to_bracket),
                  title: 'Log Out',
                  onTap: () => _logout(context),
                ),
                GyListTile(
                  leading: const Icon(
                    FlowbiteOutlineIcons.trash,
                    color: BidBountyTheme.crimson,
                  ),
                  title: 'Delete Account',
                  subtitle: 'Sign out and anonymize your account',
                  destructive: true,
                  onTap: () => _deleteAccount(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
