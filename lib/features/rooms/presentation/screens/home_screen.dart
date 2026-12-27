import 'dart:io';

import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../../tournaments/presentation/bloc/tournaments_cubit.dart';
import '../../data/models/room_models.dart';
import '../bloc/rooms_cubit.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _fabOpen = false;
  static bool _didInitialFetch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initOnHome());
  }

  Future<void> _initOnHome() async {
    final authCubit = context.read<AuthCubit>();
    final roomsCubit = context.read<RoomsCubit>();
    final tournamentsCubit = context.read<TournamentsCubit>();

    final hasSession = await authCubit.bootstrapOnStartup();
    if (!mounted) return;
    if (!hasSession) {
      Navigator.pushNamedAndRemoveUntil(context, '/onboarding', (_) => false);
      return;
    }

    if (!_didInitialFetch) {
      _didInitialFetch = true;
      await Future.wait([
        roomsCubit.fetchAndCache(),
        tournamentsCubit.refresh(),
      ]);
    }
  }

  Future<void> _onRefresh() async {
    await Future.wait([
      context.read<RoomsCubit>().refresh(),
      context.read<AuthCubit>().refreshProfile(),
    ]);
  }

  void _openRoom(RoomSummaryModel room) {
    final route = switch (room.status) {
      'LIVE' || 'PAUSED' => '/auction',
      'COMPLETED' || 'ARCHIVED' => '/squads',
      _ => '/lobby',
    };
    Navigator.pushNamed(context, route, arguments: room.id);
  }

  void _navigateAndCloseFab(String route) {
    setState(() => _fabOpen = false);
    Navigator.pushNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final roomsState = context.watch<RoomsCubit>().state;
    final user = context.watch<AuthCubit>().state.user;
    final userInitials = initialsFrom(user?.name ?? 'BB');

    return Scaffold(
      backgroundColor: t.background,
      body: Stack(
        children: [
          SafeArea(
            bottom: !Platform.isIOS,
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  child: Row(
                    children: [
                      Text(
                        'Rooms',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: t.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      GyIconButton(
                        icon: FlowbiteOutlineIcons.bell,
                        shape: GyIconButtonShape.circle,
                        variant: GyIconButtonVariant.outlined,
                        size: GyIconButtonSize.sm,
                        onPressed: () => GyDynamicToast.show(
                          context,
                          title: 'No new notifications',
                          tone: GyTone.neutral,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, '/settings'),
                        child: GyAvatar(
                          initials: userInitials,
                          size: GyAvatarSize.sm,
                          backgroundColor: t.surfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: t.primary,
                    onRefresh: _onRefresh,
                    child: _buildContent(roomsState),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          // Scrim overlay when FAB menu is open
          if (_fabOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _fabOpen = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  color: t.textPrimary.withValues(alpha: 0.22),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: _ExpandableRoomFab(
        open: _fabOpen,
        onToggle: () => setState(() => _fabOpen = !_fabOpen),
        onCreateRoom: () => _navigateAndCloseFab('/create-room'),
        onJoinRoom: () => _navigateAndCloseFab('/join-room'),
      ),
    );
  }

  Widget _buildContent(RoomsState roomsState) {
    final t = BidBountyTheme.of(context);

    if (roomsState.loading && roomsState.rooms.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: const [
          GySkeleton(height: 96, radius: 20),
          SizedBox(height: 12),
          GySkeleton(height: 96, radius: 20),
        ],
      );
    }

    if (roomsState.error != null && roomsState.rooms.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          GyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Could not load rooms',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: t.danger,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  roomsState.error!,
                  style: TextStyle(
                    fontSize: 13,
                    color: t.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                GyButton(
                  label: 'Retry',
                  size: GyButtonSize.sm,
                  variant: GyButtonVariant.outlined,
                  onPressed: _onRefresh,
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (roomsState.rooms.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 32),
            children: [
              SizedBox(
                height: constraints.maxHeight,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      FlowbiteOutlineIcons.users_group,
                      size: 44,
                      color: t.textSecondary,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No rooms yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap + to create a room or join one with an invite code.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: t.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        const SizedBox(height: 12),
        ...roomsState.rooms.map(
          (room) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _RoomCard(
              room: room,
              onTap: () => _openRoom(room),
            ),
          ),
        ),
      ],
    );
  }
}

class _ExpandableRoomFab extends StatelessWidget {
  const _ExpandableRoomFab({
    required this.open,
    required this.onToggle,
    required this.onCreateRoom,
    required this.onJoinRoom,
  });

  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onCreateRoom;
  final VoidCallback onJoinRoom;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (open) ...[
          _FabActionPill(
            icon: FlowbiteOutlineIcons.grid,
            label: 'Join Room',
            primary: false,
            onTap: onJoinRoom,
          ),
          const SizedBox(height: 10),
          _FabActionPill(
            icon: FlowbiteOutlineIcons.plus,
            label: 'Create Room',
            primary: true,
            onTap: onCreateRoom,
          ),
          const SizedBox(height: 12),
        ],
        GyPressable(
          onTap: onToggle,
          child: Container(
            width: 58,
            height: 58,
            decoration: ShapeDecoration(
              color: t.primary,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              shadows: [
                BoxShadow(
                  color: t.primary.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: AnimatedRotation(
              turns: open ? 0.125 : 0,
              duration: const Duration(milliseconds: 180),
              child: Icon(
                FlowbiteOutlineIcons.plus,
                color: t.onPrimary,
                size: 24,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FabActionPill extends StatelessWidget {
  const _FabActionPill({
    required this.icon,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final bg = primary ? t.primary : t.surface;
    final fg = primary ? t.onPrimary : t.textPrimary;

    return GyPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: ShapeDecoration(
          color: bg,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(16),
            side: primary ? BorderSide.none : BorderSide(color: t.border),
          ),
          shadows: [
            BoxShadow(
              color: t.textPrimary.withValues(alpha: 0.09),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: fg),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room, required this.onTap});

  final RoomSummaryModel room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return GyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  room.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
                ),
              ),
              RoomStatusBadge(status: room.status),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${room.tournamentName} • ${room.memberCount}/${room.maxMembers} members',
            style: TextStyle(
              fontSize: 12.5,
              color: t.textSecondary,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: GyDivider(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${room.myTeamName} • ₹${room.myBalance}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: t.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: t.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  room.inviteCode,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: t.onPrimarySoft,
                    letterSpacing: 0.6,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
