import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/network/ws_client.dart';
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
  int _secondsLeft = 0;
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
      if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      return;
    }

    _sub = _ws.events.listen((event) {
      if (!mounted) return;
      switch (event['type']) {
        case 'SNAPSHOT':
          final snap = AuctionSnapshotModel.fromJson(event);
          setState(() {
            _snapshot = snap;
            _lot = snap.currentLot;
          });
          _syncTimer(_lot?.endsAt);
          break;
        case 'LOT_OPENED':
          final rawLot = event['lot'];
          if (rawLot is Map) {
            final lot = LotViewModel.fromJson(Map<String, dynamic>.from(rawLot));
            setState(() {
              _lot = lot;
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
          setState(() => _statusMessage = event['message']?.toString());
          break;
        case 'LOT_CLOSED':
          setState(() {
            _statusMessage = event['status'] == 'SOLD'
                ? 'Sold to ${event['winnerTeamName']} for ${event['price']}'
                : 'Player unsold';
          });
          break;
        case 'PAUSED':
          _tick?.cancel();
          setState(() => _statusMessage = 'Auction paused by creator');
          break;
        case 'RESUMED':
          setState(() => _statusMessage = 'Auction resumed');
          _syncTimer(_parseIso(event['endsAt']));
          break;
        case 'COMPLETED':
          _tick?.cancel();
          Navigator.pushReplacementNamed(context, '/squads', arguments: _roomId);
          break;
        case 'AUTH_FAILED':
        case 'ERROR':
          setState(() => _statusMessage = event['message']?.toString());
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

  @override
  void dispose() {
    _tick?.cancel();
    _sub?.cancel();
    _ws.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lot = _lot;
    final isCreator = _snapshot?.isCreator ?? false;
    final nextBid = lot?.effectiveNextBid ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(_snapshot?.name ?? 'Live Auction'),
        actions: [
          IconButton(
            icon: const Icon(Icons.groups),
            onPressed: () =>
                Navigator.pushNamed(context, '/squads', arguments: _roomId),
          ),
          IconButton(
            icon: const Icon(Icons.leaderboard),
            onPressed: () =>
                Navigator.pushNamed(context, '/leaderboard', arguments: _roomId),
          ),
        ],
      ),
      body: lot == null
          ? const Center(child: Text('Waiting for next lot...'))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            'Round ${lot.round} • Cat ${lot.player.categoryCode} • ${lot.player.role}',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            lot.player.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(lot.player.realTeam),
                          const SizedBox(height: 16),
                          Text(
                            'Timer: ${_secondsLeft}s',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            lot.currentBid == null
                                ? 'Base Price: ${lot.player.basePrice}'
                                : 'Current Bid: ${lot.currentBid} (${lot.leaderTeamName ?? ''})',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () =>
                              _ws.placeBid(lotId: lot.lotId, amount: nextBid),
                          child: Text('Bid $nextBid'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _ws.skipLot(lot.lotId),
                          child: const Text('Skip'),
                        ),
                      ),
                    ],
                  ),
                  if (isCreator) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        TextButton(
                          onPressed: _ws.pauseAuction,
                          child: const Text('Pause'),
                        ),
                        TextButton(
                          onPressed: _ws.resumeAuction,
                          child: const Text('Resume'),
                        ),
                      ],
                    ),
                  ],
                  if (_statusMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _statusMessage!,
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
