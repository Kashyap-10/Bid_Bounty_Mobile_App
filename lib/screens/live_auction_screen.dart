import 'dart:async';
import 'package:flutter/material.dart';
import '../models/auction_models.dart';
import '../services/appwrite_service.dart';
import '../services/auction_ws_service.dart';

class LiveAuctionScreen extends StatefulWidget {
  const LiveAuctionScreen({super.key});

  @override
  State<LiveAuctionScreen> createState() => _LiveAuctionScreenState();
}

class _LiveAuctionScreenState extends State<LiveAuctionScreen> {
  final _ws = AuctionWsService();
  RoomSnapshot? _snapshot;
  LotState? _lot;
  String? _roomId;
  String? _statusMessage;
  int _secondsLeft = 0;
  Timer? _tick;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments as String?;
    if (arg != null && _roomId == null) {
      _roomId = arg;
      _connect(arg);
    }
  }

  Future<void> _connect(String roomId) async {
    final jwt = await AppwriteService.instance.createAuctionJwt();
    _ws.events.listen((event) {
      if (!mounted) return;
      switch (event['type']) {
        case 'snapshot':
          final snap = RoomSnapshot.fromJson(event['snapshot'] as Map<String, dynamic>);
          setState(() {
            _snapshot = snap;
            _lot = snap.currentLot;
          });
          _syncTimer(_lot?.endsAt);
          break;
        case 'lot_opened':
          final lot = LotState.fromJson(event['lot'] as Map<String, dynamic>);
          setState(() {
            _lot = lot;
            _statusMessage = null;
          });
          _syncTimer((event['endsAt'] as num?)?.toInt());
          break;
        case 'bid_accepted':
          setState(() {
            if (_lot != null) {
              _lot = LotState(
                lotId: _lot!.lotId,
                player: _lot!.player,
                round: _lot!.round,
                status: 'open',
                basePrice: _lot!.basePrice,
                increment: _lot!.increment,
                currentBid: (event['amount'] as num).toInt(),
                highestBidderId: event['memberId'] as String?,
                highestBidderTeam: event['teamName'] as String?,
                endsAt: (event['endsAt'] as num?)?.toInt(),
              );
            }
          });
          _syncTimer((event['endsAt'] as num?)?.toInt());
          break;
        case 'bid_rejected':
          setState(() => _statusMessage = event['reason'] as String?);
          break;
        case 'lot_closed':
          setState(() {
            _statusMessage = event['status'] == 'sold'
                ? 'Sold to ${event['winnerTeam']} for ${event['price']}'
                : 'Player unsold';
          });
          break;
        case 'paused':
          _tick?.cancel();
          setState(() => _statusMessage = 'Auction paused by creator');
          break;
        case 'completed':
          _tick?.cancel();
          Navigator.pushReplacementNamed(context, '/squads', arguments: _roomId);
          break;
      }
    });
    _ws.connect(jwt: jwt, roomId: roomId);
  }

  void _syncTimer(int? endsAtMs) {
    _tick?.cancel();
    if (endsAtMs == null) {
      setState(() => _secondsLeft = 0);
      return;
    }
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final rem = ((endsAtMs - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
      if (mounted) setState(() => _secondsLeft = rem < 0 ? 0 : rem);
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _ws.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lot = _lot;
    final nextBid = lot == null
        ? 0
        : (lot.currentBid == null ? lot.basePrice : lot.currentBid! + lot.increment);

    return Scaffold(
      appBar: AppBar(
        title: Text(_snapshot?.name ?? 'Live Auction'),
        actions: [
          IconButton(
            icon: const Icon(Icons.groups),
            onPressed: () => Navigator.pushNamed(context, '/squads', arguments: _roomId),
          ),
          IconButton(
            icon: const Icon(Icons.leaderboard),
            onPressed: () => Navigator.pushNamed(context, '/leaderboard', arguments: _roomId),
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
                            'Round ${lot.round} • Cat ${lot.player.category} • ${lot.player.role}',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(lot.player.name, style: Theme.of(context).textTheme.headlineSmall),
                          Text(lot.player.realTeam),
                          const SizedBox(height: 16),
                          Text('Timer: ${_secondsLeft}s', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Text(
                            lot.currentBid == null
                                ? 'Base Price: ${lot.basePrice}'
                                : 'Current Bid: ${lot.currentBid} (${lot.highestBidderTeam ?? ''})',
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
                          onPressed: () => _ws.placeBid(lotId: lot.lotId, amount: nextBid),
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      TextButton(onPressed: _ws.pauseAuction, child: const Text('Pause')),
                      TextButton(onPressed: _ws.resumeAuction, child: const Text('Resume')),
                    ],
                  ),
                  if (_statusMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_statusMessage!, textAlign: TextAlign.center),
                    ),
                ],
              ),
            ),
    );
  }
}
