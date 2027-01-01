import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../data/models/room_models.dart';

/// Bottom sheet displaying all players in the currently running category pool.
class PoolBottomSheet extends StatelessWidget {
  const PoolBottomSheet({
    super.key,
    required this.pool,
    required this.loading,
    required this.onRefresh,
  });

  final RoomPoolModel? pool;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final currentPool = pool;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: t.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: t.track,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentPool != null &&
                                currentPool.categoryCode.isNotEmpty
                            ? 'CAT ${currentPool.categoryCode} Pool'
                            : 'Category Pool',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: t.textPrimary,
                        ),
                      ),
                      if (currentPool != null)
                        Text(
                          'Round ${currentPool.round} • ${currentPool.totalPlayers} players',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: t.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                GyIconButton(
                  icon: FlowbiteOutlineIcons.rotate,
                  shape: GyIconButtonShape.circle,
                  variant: GyIconButtonVariant.outlined,
                  size: GyIconButtonSize.sm,
                  onPressed: onRefresh,
                ),
              ],
            ),
          ),
          if (currentPool != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: _PoolStatPill(
                      label: 'SOLD',
                      count: currentPool.soldCount,
                      bg: t.primarySoft,
                      fg: t.onPrimarySoft,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PoolStatPill(
                      label: 'UNSOLD',
                      count: currentPool.unsoldCount,
                      bg: t.dangerSoft,
                      fg: t.danger,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PoolStatPill(
                      label: 'LEFT',
                      count: currentPool.remainingCount,
                      bg: t.surfaceMuted,
                      fg: t.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          const GyDivider(),
          Flexible(
            child: loading && currentPool == null
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: GyRingLoader()),
                  )
                : currentPool == null || currentPool.players.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            'No players in this pool yet.',
                            style: TextStyle(color: t.textSecondary),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: currentPool.players.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final p = currentPool.players[i];
                          return _PoolPlayerTile(
                            player: p,
                            isCurrentLot: currentPool.currentLotId == p.lotId,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _PoolStatPill extends StatelessWidget {
  const _PoolStatPill({
    required this.label,
    required this.count,
    required this.bg,
    required this.fg,
  });

  final String label;
  final int count;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PoolPlayerTile extends StatelessWidget {
  const _PoolPlayerTile({
    required this.player,
    required this.isCurrentLot,
  });

  final PoolPlayerModel player;
  final bool isCurrentLot;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final status = player.status.toUpperCase();
    final isSold = status == 'SOLD';
    final isUnsold = status == 'UNSOLD';
    final isOpen = status == 'OPEN' || isCurrentLot;

    final (statusBg, statusFg, statusLabel) = isSold
        ? (t.primarySoft, t.onPrimarySoft, 'SOLD')
        : isUnsold
            ? (t.dangerSoft, t.danger, 'UNSOLD')
            : isOpen
                ? (t.primary, t.onPrimary, 'LIVE')
                : (t.surfaceMuted, t.textSecondary, 'UPCOMING');

    final displayAmount = player.price ?? player.currentBid ?? player.basePrice;

    return GyCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      selected: isOpen,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        player.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: t.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    PillTag(
                      label: statusLabel,
                      background: statusBg,
                      foreground: statusFg,
                    ),
                  ],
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
                      background: t.roleChip.background,
                      foreground: t.roleChip.foreground,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹$displayAmount',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: isSold ? t.primaryPressed : t.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (player.leaderTeamName != null &&
                  player.leaderTeamName!.isNotEmpty)
                Text(
                  player.leaderTeamName!,
                  style: TextStyle(
                    fontSize: 11,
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
