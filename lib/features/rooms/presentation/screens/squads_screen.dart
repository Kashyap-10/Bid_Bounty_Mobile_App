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

class SquadsScreen extends StatefulWidget {
  const SquadsScreen({super.key});

  @override
  State<SquadsScreen> createState() => _SquadsScreenState();
}

class _SquadsScreenState extends State<SquadsScreen> {
  List<SquadViewModel> _squads = const [];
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
      _loadSquads(parsedId);
    }
  }

  Future<void> _loadSquads(int roomId) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final squads = await ServiceLocator.roomRepository.getSquads(roomId);
      if (!mounted) return;
      final myId = context.read<AuthCubit>().state.user?.id;
      setState(() {
        _squads = squads;
        _myUserId = myId;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  SquadViewModel? get _mySquad {
    if (_squads.isEmpty) return null;
    for (final s in _squads) {
      if (s.userId == _myUserId) return s;
    }
    return _squads.first;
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
                      'Squads',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  GyButton(
                    label: 'Standings',
                    variant: GyButtonVariant.outlined,
                    size: GyButtonSize.sm,
                    leading: const Icon(FlowbiteOutlineIcons.chart, size: 14),
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/leaderboard',
                      arguments: _roomId,
                    ),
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
                  GySegment(value: 0, label: 'My Squad'),
                  GySegment(value: 1, label: 'All Squads'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _loading
                  ? const Center(child: GyRingLoader())
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            style: TextStyle(color: t.danger),
                          ),
                        )
                      : _tab == 0
                          ? _buildMySquad()
                          : _buildAllSquads(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMySquad() {
    final t = BidBountyTheme.of(context);
    final squad = _mySquad;
    if (squad == null) {
      return Center(
        child: Text(
          'No squad found yet.',
          style: TextStyle(color: t.textSecondary),
        ),
      );
    }

    final progress = squad.squadSize == 0
        ? 0.0
        : (squad.squadCount / squad.squadSize).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        GyCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          squad.teamName,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                        Text(
                          squad.displayName,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: t.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PillTag(
                    label: '${squad.squadCount} / ${squad.squadSize}',
                    background: t.primarySoft,
                    foreground: t.onPrimarySoft,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: t.track,
                  valueColor: AlwaysStoppedAnimation(t.primary),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REMAINING',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: t.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '₹${squad.balance}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: t.primaryPressed,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TOTAL SPENT',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: t.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '₹${squad.spent}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (squad.players.isEmpty)
          GyCard(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'No players bought yet.',
                style: TextStyle(color: t.textSecondary),
              ),
            ),
          )
        else
          GyCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < squad.players.length; i++) ...[
                  _PlayerRow(player: squad.players[i]),
                  if (i < squad.players.length - 1) const GyDivider(),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAllSquads() {
    final t = BidBountyTheme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: _squads.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final squad = _squads[i];
        return GyCard(
          padding: EdgeInsets.zero,
          child: ExpansionTile(
            shape: const Border(),
            title: Text(
              squad.teamName,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: t.textPrimary,
              ),
            ),
            subtitle: Text(
              '${squad.squadCount}/${squad.squadSize} • Bal ₹${squad.balance} • Spent ₹${squad.spent}',
              style: TextStyle(
                fontSize: 12.5,
                color: t.textSecondary,
              ),
            ),
            children: squad.players.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No players bought yet.',
                        style: TextStyle(color: t.textSecondary),
                      ),
                    ),
                  ]
                : [
                    for (var j = 0; j < squad.players.length; j++) ...[
                      const GyDivider(),
                      _PlayerRow(player: squad.players[j]),
                    ],
                  ],
          ),
        );
      },
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({required this.player});

  final SquadPlayerModel player;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final catColors = t.categoryColors(player.categoryCode);
    final roleColors = t.roleChip;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      player.realTeam,
                      style: TextStyle(
                        fontSize: 12,
                        color: t.textSecondary,
                      ),
                    ),
                    PillTag(
                      label: player.role,
                      background: roleColors.background,
                      foreground: roleColors.foreground,
                    ),
                    PillTag(
                      label: player.categoryCode,
                      background: catColors.background,
                      foreground: catColors.foreground,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${player.price}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'R${player.round}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: t.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
