import 'dart:async';
import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/network/ws_client.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../data/models/room_models.dart';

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
          break;
        case 'LOT_OPENED':
          final rawLot = event['lot'];
          if (rawLot is Map) {
            final lot =
                LotViewModel.fromJson(Map<String, dynamic>.from(rawLot));
            setState(() {
              _lot = lot;
              _isPaused = false;
              _statusMessage = null;
            });
            _syncTimer(lot.endsAt ?? _parseIso(event['endsAt']));
          }
          break;
        case 'BID_ACCEPTED':
          final rawLot = event['lot'];
          setState(() {
            if (rawLot is Map) {
              _lot = LotViewModel.fromJson({
                ...Map<String, dynamic>.from(rawLot),
                'leaderTeamName': event['teamName'],
              });
            }
            _statusMessage = null;
          });
          _syncTimer(_lot?.endsAt ?? _parseIso(event['endsAt']));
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
          });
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
          _syncTimer(_parseIso(event['endsAt']));
          break;
        case 'COMPLETED':
          _tick?.cancel();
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

  @override
  void dispose() {
    _tick?.cancel();
    _sub?.cancel();
    _ws.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    final lot = _lot;
    final me = _myMember;
    final isCreator = snap?.isCreator ?? false;
    final nextBid = lot?.effectiveNextBid ?? 0;
    final isLeading =
        lot != null && snap != null && lot.leaderId == snap.myMemberId;
    final hasSkipped =
        lot != null && snap != null && lot.skippedMemberIds.contains(snap.myMemberId);
    final squadSize = snap?.squadSize ?? 11;
    final myBalance = me?.balance ?? 0;
    final mySquadCount = me?.squadCount ?? 0;
    final emptySlots = (squadSize - mySquadCount).clamp(0, squadSize);
    final maxSafe = emptySlots <= 0 ? 0 : myBalance;

    return Scaffold(
      backgroundColor: BidBountyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar matching Stitch Live Auction Room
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            snap?.name ?? 'Live Auction',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: BidBountyTheme.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        RoomStatusBadge(status: _isPaused ? 'PAUSED' : 'LIVE'),
                      ],
                    ),
                  ),
                  GyIconButton(
                    icon: FlowbiteOutlineIcons.users_group,
                    shape: GyIconButtonShape.circle,
                    variant: GyIconButtonVariant.outlined,
                    size: GyIconButtonSize.sm,
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/squads',
                      arguments: _roomId,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GyIconButton(
                    icon: FlowbiteOutlineIcons.chart,
                    shape: GyIconButtonShape.circle,
                    variant: GyIconButtonVariant.outlined,
                    size: GyIconButtonSize.sm,
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/leaderboard',
                      arguments: _roomId,
                    ),
                  ),
                  if (isCreator) ...[
                    const SizedBox(width: 6),
                    GyIconButton(
                      icon: _isPaused
                          ? FlowbiteOutlineIcons.play
                          : FlowbiteOutlineIcons.pause,
                      shape: GyIconButtonShape.circle,
                      variant: GyIconButtonVariant.outlined,
                      size: GyIconButtonSize.sm,
                      onPressed: _isPaused ? _ws.resumeAuction : _ws.pauseAuction,
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: lot == null
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GyRingLoader(),
                          SizedBox(height: 12),
                          Text(
                            'Waiting for next lot...',
                            style: TextStyle(color: BidBountyTheme.inkSecondary),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: [
                        // BALANCE | SQUAD | MAX SAFE strip
                        GyCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _StatMini(
                                  label: 'BALANCE',
                                  value: '₹$myBalance',
                                  valueColor: BidBountyTheme.emerald,
                                ),
                              ),
                              const SizedBox(
                                height: 28,
                                child: VerticalDivider(
                                  color: BidBountyTheme.hairline,
                                ),
                              ),
                              Expanded(
                                child: _StatMini(
                                  label: 'SQUAD',
                                  value: '$mySquadCount / $squadSize',
                                  valueColor: BidBountyTheme.ink,
                                ),
                              ),
                              const SizedBox(
                                height: 28,
                                child: VerticalDivider(
                                  color: BidBountyTheme.hairline,
                                ),
                              ),
                              Expanded(
                                child: _StatMini(
                                  label: 'MAX SAFE',
                                  value: '₹$maxSafe',
                                  valueColor: BidBountyTheme.amber,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Hero Player Spotlight Card
                        GyCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  PillTag(
                                    label: 'ROUND ${lot.round}',
                                    background: BidBountyTheme.raised,
                                    foreground: BidBountyTheme.inkSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  PillTag(
                                    label: 'CAT ${lot.player.categoryCode}',
                                    background: BidBountyTheme.amberTint,
                                    foreground: BidBountyTheme.amber,
                                  ),
                                  const SizedBox(width: 6),
                                  PillTag(
                                    label: lot.player.role,
                                    background: BidBountyTheme.indigoTint,
                                    foreground: BidBountyTheme.indigo,
                                  ),
                                  const Spacer(),
                                  Text(
                                    'LOT #${lot.position.toString().padLeft(2, '0')}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: BidBountyTheme.inkFaint,
                                      fontFeatures: [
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
                                          style: const TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            color: BidBountyTheme.ink,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          lot.player.realTeam,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: BidBountyTheme.inkSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Text(
                                              'Base ₹${lot.player.basePrice}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color:
                                                    BidBountyTheme.inkSecondary,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              '+₹${lot.player.increment} min step',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: BidBountyTheme.emerald,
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
                              // Current Bid emerald box
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: BidBountyTheme.emeraldTint,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isLeading
                                        ? BidBountyTheme.emerald
                                        : BidBountyTheme.emeraldBorder,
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
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  BidBountyTheme.inkSecondary,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          GyAnimatedCounter(
                                            value: lot.currentBid ??
                                                lot.player.basePrice,
                                            prefix: '₹',
                                            animateOnMount: false,
                                            style: const TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.w800,
                                              color: BidBountyTheme.emerald,
                                              letterSpacing: -0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (lot.currentBid != null)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            lot.leaderTeamName ?? 'Leader',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: BidBountyTheme.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          if (isLeading)
                                            const PillTag(
                                              label: 'You are leading',
                                              background:
                                                  BidBountyTheme.emerald,
                                              foreground: Colors.white,
                                            ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        // TABLE STATUS pills
                        if (snap != null && snap.members.isNotEmpty) ...[
                          const Text(
                            'TABLE STATUS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: BidBountyTheme.inkFaint,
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
                                  background: BidBountyTheme.emerald,
                                  foreground: Colors.white,
                                  leadingIcon: FlowbiteOutlineIcons.fire,
                                );
                              }
                              return PillTag(
                                label: skipped
                                    ? '${m.teamName} • Skipped'
                                    : m.teamName,
                                background: skipped
                                    ? BidBountyTheme.raised
                                    : BidBountyTheme.surface,
                                foreground: skipped
                                    ? BidBountyTheme.inkFaint
                                    : BidBountyTheme.ink,
                                borderColor: BidBountyTheme.hairline,
                              );
                            }).toList(),
                          ),
                        ],
                        if (_statusMessage != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: BidBountyTheme.amberTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _statusMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: BidBountyTheme.amber,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            // Sticky bottom bidding console
            if (lot != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: const BoxDecoration(
                  color: BidBountyTheme.surface,
                  border: Border(
                    top: BorderSide(color: BidBountyTheme.hairline),
                  ),
                ),
                child: Row(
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
                              ? Colors.white
                              : BidBountyTheme.inkFaint,
                        ),
                        enabled: !_isPaused && !isLeading && !hasSkipped,
                        onPressed: () =>
                            _ws.placeBid(lotId: lot.lotId, amount: nextBid),
                      ),
                    ),
                  ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: BidBountyTheme.inkFaint,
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
