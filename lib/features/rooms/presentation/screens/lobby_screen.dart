import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/network/ws_client.dart';
import '../../data/models/room_models.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  late final AuctionWsClient _ws;
  StreamSubscription<Map<String, dynamic>>? _sub;
  AuctionSnapshotModel? _snapshot;
  int? _roomId;
  String? _error;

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
          setState(() {
            _snapshot = AuctionSnapshotModel.fromJson(event);
            _error = null;
          });
          if (_snapshot?.status == 'LIVE' || _snapshot?.status == 'PAUSED') {
            Navigator.pushReplacementNamed(context, '/auction', arguments: _roomId);
          }
          break;
        case 'LOT_OPENED':
          Navigator.pushReplacementNamed(context, '/auction', arguments: _roomId);
          break;
        case 'AUTH_FAILED':
        case 'ERROR':
          setState(() => _error = event['message']?.toString());
          break;
      }
    });

    _ws.connect(roomId: roomId, accessToken: token);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ws.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    return Scaffold(
      appBar: AppBar(title: Text(snap?.name ?? 'Room Lobby')),
      body: snap == null
          ? Center(
              child: _error != null
                  ? Text(_error!, style: const TextStyle(color: Colors.redAccent))
                  : const CircularProgressIndicator(),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Invite Code: ${snap.inviteCode} • Squad Size: ${snap.squadSize} • Members: ${snap.members.length}/${snap.maxMembers}',
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      itemCount: snap.members.length,
                      itemBuilder: (_, i) {
                        final m = snap.members[i];
                        return ListTile(
                          title: Text(m.teamName),
                          subtitle: Text('${m.displayName} • Balance: ${m.balance}'),
                          trailing: m.creator ? const Chip(label: Text('Creator')) : null,
                        );
                      },
                    ),
                  ),
                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                    const SizedBox(height: 8),
                  ],
                  if (snap.isCreator)
                    FilledButton(
                      onPressed: _ws.startAuction,
                      child: const Text('Start Auction'),
                    ),
                ],
              ),
            ),
    );
  }
}
