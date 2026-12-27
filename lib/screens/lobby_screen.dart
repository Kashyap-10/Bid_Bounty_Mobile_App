import 'package:flutter/material.dart';
import '../models/auction_models.dart';
import '../services/appwrite_service.dart';
import '../services/auction_ws_service.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final _ws = AuctionWsService();
  RoomSnapshot? _snapshot;
  String? _roomId;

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
      if (event['type'] == 'snapshot') {
        setState(() {
          _snapshot = RoomSnapshot.fromJson(event['snapshot'] as Map<String, dynamic>);
        });
      } else if (event['type'] == 'lot_opened') {
        Navigator.pushReplacementNamed(context, '/auction', arguments: _roomId);
      }
    });
    _ws.connect(jwt: jwt, roomId: roomId);
  }

  @override
  void dispose() {
    _ws.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    return Scaffold(
      appBar: AppBar(title: Text(snap?.name ?? 'Room Lobby')),
      body: snap == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Squad Size: ${snap.squadSize} | Members: ${snap.members.length}'),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      itemCount: snap.members.length,
                      itemBuilder: (_, i) {
                        final m = snap.members[i];
                        return ListTile(
                          title: Text(m.teamName),
                          subtitle: Text('Balance: ${m.balance}'),
                          trailing: m.isCreator ? const Chip(label: Text('Creator')) : null,
                        );
                      },
                    ),
                  ),
                  FilledButton(
                    onPressed: _ws.startAuction,
                    child: const Text('Start Auction (Creator)'),
                  ),
                ],
              ),
            ),
    );
  }
}
