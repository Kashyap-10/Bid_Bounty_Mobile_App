import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../data/models/room_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<RoomSummaryModel> _rooms = const [];
  String _userInitials = 'BB';
  bool _loading = true;
  bool _fabOpen = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ServiceLocator.roomRepository.listMyRooms(),
        ServiceLocator.authRepository.getMe(),
      ]);
      if (!mounted) return;
      final rooms = results[0] as List<RoomSummaryModel>;
      final me = results[1] as dynamic;
      setState(() {
        _rooms = rooms;
        _userInitials = initialsFrom((me.name as String?) ?? 'BB');
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openRoom(RoomSummaryModel room) {
    final route = switch (room.status) {
      'LIVE' || 'PAUSED' => '/auction',
      'COMPLETED' || 'ARCHIVED' => '/squads',
      _ => '/lobby',
    };
    Navigator.pushNamed(context, route, arguments: room.id)
        .then((_) => _loadData());
  }

  void _navigateAndCloseFab(String route) {
    setState(() => _fabOpen = false);
    Navigator.pushNamed(context, route).then((_) => _loadData());
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _rooms
        .where((r) =>
            r.status == 'LIVE' || r.status == 'LOBBY' || r.status == 'PAUSED')
        .length;

    return Scaffold(
      backgroundColor: BidBountyTheme.canvas,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      const Text(
                        'Rooms',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: BidBountyTheme.ink,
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
                          initials: _userInitials,
                          size: GyAvatarSize.sm,
                          backgroundColor: BidBountyTheme.raised,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: BidBountyTheme.emerald,
                    onRefresh: _loadData,
                    child: _buildContent(activeCount),
                  ),
                ),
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
                  color: BidBountyTheme.ink.withValues(alpha: 0.22),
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

  Widget _buildContent(int activeCount) {
    if (_loading) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: const [
          GySkeleton(height: 96, radius: 20),
          SizedBox(height: 12),
          GySkeleton(height: 96, radius: 20),
        ],
      );
    }

    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          GyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Could not load rooms',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: BidBountyTheme.crimson,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: BidBountyTheme.inkSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                GyButton(
                  label: 'Retry',
                  size: GyButtonSize.sm,
                  variant: GyButtonVariant.outlined,
                  onPressed: _loadData,
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_rooms.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 32),
            children: [
              SizedBox(
                height: constraints.maxHeight,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      FlowbiteOutlineIcons.users_group,
                      size: 44,
                      color: BidBountyTheme.inkFaint,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'No rooms yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: BidBountyTheme.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Tap + to create a room or join one with an invite code.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: BidBountyTheme.inkSecondary,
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
        ..._rooms.map(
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
              color: BidBountyTheme.emerald,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              shadows: const [
                BoxShadow(
                  color: Color(0x330B6B4F),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: AnimatedRotation(
              turns: open ? 0.125 : 0,
              duration: const Duration(milliseconds: 180),
              child: const Icon(
                FlowbiteOutlineIcons.plus,
                color: Colors.white,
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
    final bg = primary ? BidBountyTheme.emerald : BidBountyTheme.surface;
    final fg = primary ? Colors.white : BidBountyTheme.ink;

    return GyPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: ShapeDecoration(
          color: bg,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(16),
            side: primary
                ? BorderSide.none
                : const BorderSide(color: BidBountyTheme.hairline),
          ),
          shadows: const [
            BoxShadow(
              color: Color(0x1810231B),
              blurRadius: 14,
              offset: Offset(0, 4),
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
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: BidBountyTheme.ink,
                  ),
                ),
              ),
              RoomStatusBadge(status: room.status),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${room.tournamentName} • ${room.memberCount}/${room.maxMembers} members',
            style: const TextStyle(
              fontSize: 12.5,
              color: BidBountyTheme.inkSecondary,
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
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: BidBountyTheme.inkSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: BidBountyTheme.raised,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  room.inviteCode,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: BidBountyTheme.inkSecondary,
                    letterSpacing: 0.6,
                    fontFeatures: [FontFeature.tabularFigures()],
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
