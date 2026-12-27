import 'dart:io';

import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../data/models/room_models.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<StandingViewModel> _standings = const [];
  int? _roomId;
  int? _myUserId;
  int _tab = 0;
  bool _loading = true;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    final parsedId = arg is int ? arg : int.tryParse(arg?.toString() ?? '');
    if (parsedId != null && _roomId == null) {
      _roomId = parsedId;
      _loadStandings(parsedId);
    }
  }

  Future<void> _loadStandings(int roomId) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ServiceLocator.roomRepository.getStandings(roomId);
      if (!mounted) return;
      final myId = context.read<AuthCubit>().state.user?.id;
      setState(() {
        _standings = data;
        _myUserId = myId;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: !Platform.isIOS,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  GyIconButton(
                    icon: FlowbiteOutlineIcons.arrow_left,
                    shape: GyIconButtonShape.circle,
                    variant: GyIconButtonVariant.outlined,
                    size: GyIconButtonSize.sm,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Standings',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  if (_roomId != null)
                    PillTag(
                      label: 'Room #$_roomId',
                      background: t.surface,
                      foreground: t.textSecondary,
                      borderColor: t.border,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GySegmentedControl<int>(
                value: _tab,
                onChanged: (v) => setState(() => _tab = v),
                segments: const [
                  GySegment(
                    value: 0,
                    label: 'Leaderboard',
                    icon: FlowbiteOutlineIcons.chart,
                  ),
                  GySegment(
                    value: 1,
                    label: 'Matches',
                    icon: FlowbiteOutlineIcons.star,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _tab == 1
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              FlowbiteOutlineIcons.calendar_month,
                              size: 40,
                              color: t.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No published matches yet',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: t.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Match-by-match points will appear here once matches are published after your auction ends.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: t.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _loading
                      ? const Center(child: GyRingLoader())
                      : _error != null
                          ? Center(
                              child: Text(
                                _error!,
                                style: TextStyle(color: t.danger),
                              ),
                            )
                          : _standings.isEmpty
                              ? Center(
                                  child: Text(
                                    'No standings available yet.',
                                    style: TextStyle(color: t.textSecondary),
                                  ),
                                )
                              : _buildLeaderboard(),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboard() {
    final first = _standings.isNotEmpty ? _standings[0] : null;
    final second = _standings.length > 1 ? _standings[1] : null;
    final third = _standings.length > 2 ? _standings[2] : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (first != null && second != null) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _PodiumCard(
                  standing: second,
                  rankLabel: '#2',
                  winner: false,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PodiumCard(
                  standing: first,
                  rankLabel: '#1',
                  winner: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: third != null
                    ? _PodiumCard(
                        standing: third,
                        rankLabel: '#3',
                        winner: false,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        GyCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < _standings.length; i++) ...[
                _StandingRow(
                  standing: _standings[i],
                  isMe: _standings[i].userId == _myUserId,
                ),
                if (i < _standings.length - 1) const GyDivider(),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.standing,
    required this.rankLabel,
    required this.winner,
  });

  final StandingViewModel standing;
  final String rankLabel;
  final bool winner;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: winner ? 18 : 14),
      decoration: ShapeDecoration(
        color: winner ? t.podiumWinner.background : t.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: winner ? t.podiumWinner.background : t.border,
          ),
        ),
      ),
      child: Column(
        children: [
          PillTag(
            label: rankLabel,
            background: winner ? t.surface : t.surfaceMuted,
            foreground: winner ? t.podiumWinner.foreground : t.textSecondary,
          ),
          const SizedBox(height: 8),
          Text(
            standing.teamName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: winner ? 13.5 : 12.5,
              fontWeight: FontWeight.w800,
              color: winner ? t.podiumWinner.foreground : t.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${standing.total} pts',
            style: TextStyle(
              fontSize: winner ? 15 : 13.5,
              fontWeight: FontWeight.w800,
              color: winner ? t.podiumWinner.foreground : t.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({required this.standing, required this.isMe});

  final StandingViewModel standing;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final isRankOne = standing.rank == 1;

    return Container(
      color: isMe ? t.primarySoft : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: isRankOne ? t.primary : t.track,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '${standing.rank}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: isRankOne ? t.onPrimary : t.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? '${standing.teamName} (You)' : standing.teamName,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: isMe ? t.onPrimarySoft : t.textPrimary,
                  ),
                ),
                Text(
                  'Best player: ${standing.highestPlayerTotal} • Balance: ₹${standing.balance}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: t.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${standing.total} pts',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: isMe ? t.primaryPressed : t.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
