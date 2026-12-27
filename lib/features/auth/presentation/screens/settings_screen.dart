import 'dart:io';

import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../rooms/presentation/bloc/rooms_cubit.dart';
import '../../../tournaments/presentation/bloc/tournaments_cubit.dart';
import '../bloc/auth_cubit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;

  Future<void> _logout() async {
    context.read<RoomsCubit>().clear();
    context.read<TournamentsCubit>().clear();
    await context.read<AuthCubit>().logout();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/onboarding', (_) => false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final t = BidBountyTheme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This will anonymize your account and sign you out. Past room histories will stay intact as "Player".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(color: t.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    context.read<RoomsCubit>().clear();
    context.read<TournamentsCubit>().clear();
    await context.read<AuthCubit>().deleteAccount();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/onboarding', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final env = ServiceLocator.env;
    final themeMode = context.watch<ThemeCubit>().state;
    final user = context.watch<AuthCubit>().state.user;
    final name = (user?.name != null && user!.name!.trim().isNotEmpty)
        ? user.name!
        : 'Player';
    final phone = user?.phone ?? '';

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: !Platform.isIOS,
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
                Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Profile Card
            GyCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  GyAvatar(
                    initials: initialsFrom(name),
                    size: GyAvatarSize.lg,
                    backgroundColor: t.primary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                        if (phone.isNotEmpty)
                          Text(
                            phone,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: t.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  GyButton(
                    label: 'Edit Name',
                    variant: GyButtonVariant.outlined,
                    size: GyButtonSize.sm,
                    onPressed: () => Navigator.pushNamed(context, '/profile'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionLabel('APPEARANCE'),
            const SizedBox(height: 8),
            GyCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Theme',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: t.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your choice is saved across app restarts.',
                    style: TextStyle(
                      fontSize: 12,
                      color: t.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GySegmentedControl<ThemeMode>(
                    value: themeMode,
                    onChanged: (mode) =>
                        context.read<ThemeCubit>().setThemeMode(mode),
                    segments: const [
                      GySegment(
                        value: ThemeMode.light,
                        label: 'Light',
                        icon: FlowbiteOutlineIcons.sun,
                      ),
                      GySegment(
                        value: ThemeMode.dark,
                        label: 'Dark',
                        icon: FlowbiteOutlineIcons.moon,
                      ),
                      GySegment(
                        value: ThemeMode.system,
                        label: 'System',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionLabel('PREFERENCES'),
            const SizedBox(height: 8),
            GyListGroup(
              children: [
                GyListTile(
                  title: 'Push Notifications',
                  subtitle: 'Auction start & outbid alerts',
                  trailing: GySpringSwitch(
                    value: _notificationsEnabled,
                    onChanged: (v) => setState(() => _notificationsEnabled = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionLabel('APP INFO'),
            const SizedBox(height: 8),
            GyListGroup(
              children: [
                GyListTile(
                  title: 'Environment',
                  trailing: PillTag(
                    label: env.name.toUpperCase(),
                    background: t.envBadge.background,
                    foreground: t.envBadge.foreground,
                  ),
                ),
                GyListTile(
                  title: 'App Version',
                  trailing: Text(
                    'v1.0.0',
                    style: TextStyle(
                      fontSize: 13,
                      color: t.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionLabel('ACCOUNT'),
            const SizedBox(height: 8),
            GyListGroup(
              children: [
                GyListTile(
                  title: 'Log Out',
                  trailing:
                      const Icon(FlowbiteOutlineIcons.arrow_right_to_bracket),
                  onTap: _logout,
                ),
                GyListTile(
                  title: 'Delete Account',
                  destructive: true,
                  trailing: Icon(
                    FlowbiteOutlineIcons.trash,
                    color: t.danger,
                  ),
                  onTap: _confirmDeleteAccount,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: t.textSecondary,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}
