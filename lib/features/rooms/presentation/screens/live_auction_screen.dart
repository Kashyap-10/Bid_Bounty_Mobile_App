import 'dart:async';
import 'dart:io';
import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/network/ws_client.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../data/models/room_models.dart';
import '../widgets/pool_bottom_sheet.dart';

class LiveAuctionScreen extends StatefulWidget {
  const LiveAuctionScreen({super.key});

  @override
  State<LiveAuctionScreen> createState() => _LiveAuctionScreenState();
}

class _LiveAuctionScreenState extends State<LiveAuctionScreen> {
  late final AuctionWsClient _ws;
  StreamSubscription<Map<String, dynamic>>? _sub;
  AuctionSnapshotModel? _snapshot;
  LotViewModel? _lot;
  int? _roomId;
  String? _statusMessage;
  bool _isPaused = false;
  int _secondsLeft = 0;
  int _totalSeconds = 10;
  Timer? _tick;

  // Pool caching & 30s category-switch cooldown state
  RoomPoolModel? _pool;
  bool _loadingPool = false;
  String? _loadedPoolKey; // '<round>:<categoryCode>'
  int _lotsClosedInCategory = 0;
  int _categoryCooldownSeconds = 0;
  String? _nextCooldownCategory;
  bool _pausedForCooldown = false;
  Timer? _cooldownTimer;

  bool get _inCooldown => _categoryCooldownSeconds > 0;

  @override
  void initState() {
    super.initState();
    _ws = ServiceLocator.createAuctionWsClient();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    final parsedId = arg is int ? arg : int.tryParse(arg?.toString() ?? '');
    if (parsedId != null && _roomId == null) {
      _roomId = parsedId;
      _connect(parsedId);
    }
  }

  Future<void> _connect(int roomId) async {
    final token = await ServiceLocator.authRepository.getAccessToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      }
      return;
    }

    _sub = _ws.events.listen((event) {
      if (!mounted) return;
      switch (event['type']) {
        case 'SNAPSHOT':
          final snap = AuctionSnapshotModel.fromJson(event);
          final rawRules = event['rules'];
          if (rawRules is Map && rawRules['bidSeconds'] is num) {
            _totalSeconds = (rawRules['bidSeconds'] as num).toInt();
          }
          setState(() {
            _snapshot = snap;
            _lot = snap.currentLot;
            _isPaused = snap.status == 'PAUSED';
          });
          _syncTimer(_lot?.endsAt);
          if (_lot != null) {
            unawaited(_handleLotCategorySync(_lot!, triggerCooldown: false));
          }
          break;
        case 'LOT_OPENED':
          final rawLot = event['lot'];
          if (rawLot is Map) {
            final lot =
                LotViewModel.fromJson(Map<String, dynamic>.from(rawLot));
            final prevKey = _loadedPoolKey;
            final nextKey = _poolKeyFor(lot);
            final changedCategory = prevKey != null && prevKey != nextKey;
            setState(() {
              _lot = lot;
              _isPaused = false;
              _statusMessage = null;
            });
            _syncTimer(lot.endsAt ?? _parseIso(event['endsAt']));
            unawaited(
              _handleLotCategorySync(lot, triggerCooldown: changedCategory),
            );
          }
          break;
        case 'BID_ACCEPTED':
          final rawLot = event['lot'];
          final endsAt = _parseIso(event['endsAt']);
          setState(() {
            if (rawLot is Map) {
              _lot = LotViewModel.fromJson({
                ...Map<String, dynamic>.from(rawLot),
                'leaderTeamName': event['teamName'],
              });
            } else if (_lot != null) {
              _lot = _lot!.copyWith(
                currentBid: (event['currentBid'] as num?)?.toInt() ??
                    (event['amount'] as num?)?.toInt(),
                leaderId: (event['leaderId'] as num?)?.toInt() ??
                    (event['memberId'] as num?)?.toInt(),
                leaderTeamName: event['teamName']?.toString(),
                increment: (event['increment'] as num?)?.toInt(),
                nextMinimumBid: (event['nextMinimumBid'] as num?)?.toInt(),
                endsAt: endsAt,
              );
            }
            _statusMessage = null;
          });
          _syncTimer(_lot?.endsAt ?? endsAt);
          break;
        case 'LOT_SKIPPED':
          final rawSkipped = event['skippedMemberIds'];
          if (rawSkipped is List && _lot != null) {
            final skippedIds =
                rawSkipped.whereType<num>().map((e) => e.toInt()).toList();
            setState(() {
              _lot = _lot!.copyWith(skippedMemberIds: skippedIds);
            });
          }
          break;
        case 'BID_REJECTED':
          GyDynamicToast.show(
            context,
            title: event['message']?.toString() ?? 'Bid rejected',
            tone: GyTone.error,
          );
          break;
        case 'LOT_CLOSED':
          final sold = event['status'] == 'SOLD';
          setState(() {
            _statusMessage = sold
                ? 'SOLD to ${event['winnerTeamName']} for ₹${event['price']}'
                : 'Player unsold';
            if (sold && _snapshot != null) {
              final rawMembers = event['members'];
              if (rawMembers is List) {
                final updatedMembers = rawMembers
                    .whereType<Map>()
                    .map((e) => RoomMemberModel.fromJson(
                          Map<String, dynamic>.from(e),
                        ))
                    .toList();
                _snapshot = _snapshot!.copyWith(members: updatedMembers);
              } else {
                final winnerId = (event['winnerMemberId'] as num?)?.toInt();
                final winnerBalance = (event['winnerBalance'] as num?)?.toInt();
                final winnerSquadCount =
                    (event['winnerSquadCount'] as num?)?.toInt();
                if (winnerId != null) {
                  final updatedMembers = _snapshot!.members.map((m) {
                    if (m.id == winnerId) {
                      return m.copyWith(
                        balance: winnerBalance,
                        squadCount: winnerSquadCount,
                      );
                    }
                    return m;
                  }).toList();
                  _snapshot = _snapshot!.copyWith(members: updatedMembers);
                }
              }
            }
            // Patch pool locally immediately and refresh after every 25 players.
            _patchPoolOnLotClosed(event);
            _lotsClosedInCategory++;
          });
          if (_lotsClosedInCategory > 0 && _lotsClosedInCategory % 25 == 0) {
            final activeLot = _lot;
            if (activeLot != null) {
              unawaited(
                _fetchPool(
                  round: activeLot.round,
                  categoryCode: activeLot.player.categoryCode,
                ),
              );
            }
          }
          GyDynamicToast.show(
            context,
            title: _statusMessage!,
            tone: sold ? GyTone.success : GyTone.warning,
          );
          break;
        case 'PAUSED':
          _tick?.cancel();
          setState(() {
            _isPaused = true;
            _statusMessage = 'Auction paused by creator';
          });
          break;
        case 'RESUMED':
          setState(() {
            _isPaused = false;
            _statusMessage = null;
          });
          if (!_inCooldown) {
            _syncTimer(_parseIso(event['endsAt']));
          }
          break;
        case 'COMPLETED':
          _tick?.cancel();
          final rawMembers = event['members'];
          if (rawMembers is List && _snapshot != null) {
            final updatedMembers = rawMembers
                .whereType<Map>()
                .map((e) => RoomMemberModel.fromJson(
                      Map<String, dynamic>.from(e),
                    ))
                .toList();
            setState(() {
              _snapshot = _snapshot!.copyWith(
                status: 'COMPLETED',
                members: updatedMembers,
              );
            });
          }
          Navigator.pushReplacementNamed(
            context,
            '/squads',
            arguments: _roomId,
          );
          break;
        case 'AUTH_FAILED':
        case 'ERROR':
          GyDynamicToast.show(
            context,
            title: event['message']?.toString() ?? 'Connection error',
            tone: GyTone.error,
          );
          break;
      }
    });

    _ws.connect(roomId: roomId, accessToken: token);
  }

  DateTime? _parseIso(dynamic raw) {
    return raw is String ? DateTime.tryParse(raw) : null;
  }

  void _syncTimer(DateTime? endsAt) {
    _tick?.cancel();
    if (endsAt == null) {
      setState(() => _secondsLeft = 0);
      return;
    }
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final remMs = endsAt.difference(_ws.estimatedServerNow).inMilliseconds;
      final remSec = (remMs / 1000).ceil();
      if (mounted) setState(() => _secondsLeft = remSec < 0 ? 0 : remSec);
    });
  }

  RoomMemberModel? get _myMember {
    final snap = _snapshot;
    if (snap == null) return null;
    for (final m in snap.members) {
      if (m.id == snap.myMemberId) return m;
    }
    return null;
  }

  String _poolKeyFor(LotViewModel lot) =>
      '${lot.round}:${lot.player.categoryCode.toUpperCase()}';

  Future<void> _handleLotCategorySync(
    LotViewModel lot, {
    required bool triggerCooldown,
  }) async {
    final key = _poolKeyFor(lot);
    if (_loadedPoolKey == key) return;

    _loadedPoolKey = key;
    _lotsClosedInCategory = 0;

    if (triggerCooldown) {
      _startCategoryCooldown(lot.player.categoryCode);
    }

    await _fetchPool(
      round: lot.round,
      categoryCode: lot.player.categoryCode,
    );
  }

  void _startCategoryCooldown(String nextCategoryCode) {
    _cooldownTimer?.cancel();
    _tick?.cancel();

    final isCreator = _snapshot?.isCreator ?? false;
    if (isCreator && !_isPaused) {
      _pausedForCooldown = true;
      _ws.pauseAuction();
    } else {
      _pausedForCooldown = false;
    }

    setState(() {
      _categoryCooldownSeconds = 30;
      _nextCooldownCategory = nextCategoryCode;
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_categoryCooldownSeconds <= 1) {
        timer.cancel();
        final shouldResume =
            _pausedForCooldown && (_snapshot?.isCreator ?? false);
        _pausedForCooldown = false;
        setState(() {
          _categoryCooldownSeconds = 0;
          _nextCooldownCategory = null;
        });
        if (shouldResume) {
          _ws.resumeAuction();
        } else if (!_isPaused) {
          _syncTimer(_lot?.endsAt);
        }
      } else {
        setState(() => _categoryCooldownSeconds--);
      }
    });
  }

  Future<void> _fetchPool({int? round, String? categoryCode}) async {
    final roomId = _roomId;
    if (roomId == null || _loadingPool) return;
    setState(() => _loadingPool = true);
    try {
      final pool = await ServiceLocator.roomRepository.getPool(
        roomId,
        round: round,
        categoryCode: categoryCode,
      );
      if (mounted) {
        setState(() => _pool = pool);
      }
    } catch (_) {
      // Non-fatal: keep existing pool snapshot.
    } finally {
      if (mounted) setState(() => _loadingPool = false);
    }
  }

  void _patchPoolOnLotClosed(Map<String, dynamic> event) {
    final current = _pool;
    if (current == null) return;
    final closedLotId = (event['lotId'] as num?)?.toInt();
    if (closedLotId == null) return;
    final status = event['status']?.toString().toUpperCase() ?? '';
    final isSold = status == 'SOLD';
    final isUnsold = status == 'UNSOLD';
    if (!isSold && !isUnsold) return;

    var changed = false;
    final updatedPlayers = current.players.map((p) {
      if (p.lotId != closedLotId || p.status.toUpperCase() == status) {
        return p;
      }
      changed = true;
      return p.copyWith(
        status: status,
        price: isSold ? (event['price'] as num?)?.toInt() : p.price,
        leaderId: isSold ? (event['winnerMemberId'] as num?)?.toInt() : null,
        leaderTeamName: isSold ? event['winnerTeamName']?.toString() : null,
      );
    }).toList();

    if (!changed) return;
    final soldCount =
        updatedPlayers.where((p) => p.status.toUpperCase() == 'SOLD').length;
    final unsoldCount =
        updatedPlayers.where((p) => p.status.toUpperCase() == 'UNSOLD').length;
    final remainingCount = (updatedPlayers.length - soldCount - unsoldCount)
        .clamp(0, updatedPlayers.length);

    _pool = current.copyWith(
      soldCount: soldCount,
      unsoldCount: unsoldCount,
      remainingCount: remainingCount,
      players: updatedPlayers,
    );
  }

  void _openPoolSheet() {
    final activeLot = _lot;
    if (_pool == null && activeLot != null) {
      unawaited(
        _fetchPool(
          round: activeLot.round,
          categoryCode: activeLot.player.categoryCode,
        ),
      );
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return PoolBottomSheet(
            pool: _pool,
            loading: _loadingPool,
            onRefresh: () async {
              final lot = _lot;
              await _fetchPool(
                round: lot?.round,
                categoryCode: lot?.player.categoryCode,
              );
              if (ctx.mounted) setSheetState(() {});
            },
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    _cooldownTimer?.cancel();
    _sub?.cancel();
    _ws.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final snap = _snapshot;
    final lot = _lot;
    final me = _myMember;
    final isCreator = snap?.isCreator ?? false;
    final nextBid = lot?.effectiveNextBid ?? 0;
    final isLeading =
        lot != null && snap != null && lot.leaderId == snap.myMemberId;
    final hasSkipped = lot != null &&
        snap != null &&
        lot.skippedMemberIds.contains(snap.myMemberId);
    final squadSize = snap?.squadSize ?? 11;
    final myBalance = me?.balance ?? 0;
    final mySquadCount = me?.squadCount ?? 0;
    final isSquadComplete = squadSize > 0 && mySquadCount >= squadSize;

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: !Platform.isIOS,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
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
                      snap?.name ?? 'Live Auction',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  RoomStatusBadge(status: _isPaused ? 'PAUSED' : 'LIVE'),
                ],
              ),
            ),
            Expanded(
              child: _inCooldown
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: GyCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 32,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CountdownRing(
                                secondsLeft: _categoryCooldownSeconds,
                                totalSeconds: 30,
                                size: 96,
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Next Category: CAT ${_nextCooldownCategory ?? ''}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: t.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Bidding is paused for a 30-second break while the next pool loads.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: t.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : lot == null
                      ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const GyRingLoader(),
                          const SizedBox(height: 12),
                          Text(
                            'Waiting for next lot...',
                            style: TextStyle(color: t.textSecondary),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: GyCard(
                                height: 86,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _StatMini(
                                    label: 'BALANCE',
                                    value: '₹$myBalance',
                                    valueColor: t.primaryPressed,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GyCard(
                                height: 86,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _StatMini(
                                    label: 'SQUAD',
                                    value: '$mySquadCount / $squadSize',
                                    valueColor: t.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        GyCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  PillTag(
                                    label: 'ROUND ${lot.round}',
                                    background: t.surfaceMuted,
                                    foreground: t.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Builder(
                                    builder: (_) {
                                      final cat = t.categoryColors(
                                          lot.player.categoryCode);
                                      return PillTag(
                                        label: 'CAT ${lot.player.categoryCode}',
                                        background: cat.background,
                                        foreground: cat.foreground,
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  PillTag(
                                    label: lot.player.role,
                                    background: t.roleChip.background,
                                    foreground: t.roleChip.foreground,
                                  ),
                                  const Spacer(),
                                  Text(
                                    'LOT #${lot.position.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: t.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          lot.player.name,
                                          style: TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            color: t.textPrimary,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          lot.player.realTeam,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: t.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Base ₹${lot.player.basePrice}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: t.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              '+₹${lot.effectiveIncrement} min step',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: t.primaryPressed,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  CountdownRing(
                                    secondsLeft: _secondsLeft,
                                    totalSeconds: _totalSeconds,
                                    size: 72,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: t.primarySoft,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isLeading ? t.primary : t.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            lot.currentBid == null
                                                ? 'STARTING BID'
                                                : 'CURRENT BID',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: t.onPrimarySoft,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                          if (lot.currentBid != null)
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  lot.leaderTeamName ??
                                                      'Leader',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight:
                                                        FontWeight.w800,
                                                    color: t.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                if (isLeading)
                                                  PillTag(
                                                    label:
                                                        'You are leading',
                                                    background: t.primary,
                                                    foreground: t.onPrimary,
                                                  ),
                                              ],
                                            ),
                                          const SizedBox(height: 2),
                                          GyAnimatedCounter(
                                            value: lot.currentBid ??
                                                lot.player.basePrice,
                                            prefix: '₹',
                                            animateOnMount: false,
                                            style: TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.w800,
                                              color: t.primaryPressed,
                                              letterSpacing: -0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (snap != null && snap.members.isNotEmpty) ...[
                          Text(
                            'TABLE STATUS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: t.textSecondary,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: snap.members.map((m) {
                              final leading = lot.leaderId == m.id;
                              final skipped =
                                  lot.skippedMemberIds.contains(m.id);
                              if (leading) {
                                return PillTag(
                                  label: m.teamName,
                                  background: t.primary,
                                  foreground: t.onPrimary,
                                  leadingIcon: FlowbiteOutlineIcons.fire,
                                );
                              }
                              return PillTag(
                                label: skipped
                                    ? '${m.teamName} • Skipped'
                                    : m.teamName,
                                background:
                                    skipped ? t.surfaceMuted : t.surface,
                                foreground:
                                    skipped ? t.textSecondary : t.textPrimary,
                                borderColor: t.border,
                              );
                            }).toList(),
                          ),
                        ],
                        if (_statusMessage != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: t.catS.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _statusMessage!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: t.catS.foreground,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: t.background,
                border: Border(top: BorderSide(color: t.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_categoryCooldownSeconds > 0 &&
                      _nextCooldownCategory != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: t.catS.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              FlowbiteOutlineIcons.clock,
                              size: 15,
                              color: t.catS.foreground,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Next pool: CAT $_nextCooldownCategory • cooldown ${_categoryCooldownSeconds}s',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: t.catS.foreground,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionChip(
                          icon: FlowbiteOutlineIcons.users_group,
                          label: 'Squads',
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/squads',
                            arguments: _roomId,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _QuickActionChip(
                          icon: FlowbiteOutlineIcons.list,
                          label: _pool != null && _pool!.categoryCode.isNotEmpty
                              ? 'Pool (${_pool!.categoryCode})'
                              : 'Pool',
                          onTap: _openPoolSheet,
                        ),
                      ),
                      if (isCreator && !_inCooldown) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: _QuickActionChip(
                            icon: _isPaused
                                ? FlowbiteOutlineIcons.play
                                : FlowbiteOutlineIcons.pause,
                            label: _isPaused ? 'Resume' : 'Pause',
                            onTap: _isPaused
                                ? _ws.resumeAuction
                                : _ws.pauseAuction,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (lot != null && !isSquadComplete && !_inCooldown) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SizedBox(
                          width: 112,
                          child: GyButton(
                            label: 'Skip',
                            variant: GyButtonVariant.outlined,
                            size: GyButtonSize.lg,
                            enabled: !_isPaused && !isLeading && !hasSkipped,
                            onPressed: () => _ws.skipLot(lot.lotId),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GyButton(
                            label: isLeading ? 'Leading' : 'Bid ₹$nextBid',
                            size: GyButtonSize.lg,
                            expand: true,
                            leading: Icon(
                              FlowbiteOutlineIcons.scale_balanced,
                              size: 18,
                              color: (!_isPaused && !isLeading && !hasSkipped)
                                  ? t.onPrimary
                                  : t.textSecondary,
                            ),
                            enabled: !_isPaused && !isLeading && !hasSkipped,
                            onPressed: () =>
                                _ws.placeBid(lotId: lot.lotId, amount: nextBid),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return GyPressable(
      onTap: onTap,
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: t.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: t.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: t.textPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: t.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatMini extends StatelessWidget {
  const _StatMini({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: t.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
