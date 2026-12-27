import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../data/models/room_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<RoomSummaryModel> _rooms = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rooms = await ServiceLocator.roomRepository.listMyRooms();
      if (mounted) setState(() => _rooms = rooms);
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
    Navigator.pushNamed(context, route, arguments: room.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Friends Auction'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadRooms,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Create Room'),
              onPressed: () => Navigator.pushNamed(context, '/create-room')
                  .then((_) => _loadRooms()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.group_add_outlined),
              label: const Text('Join Room with Invite Code'),
              onPressed: () => Navigator.pushNamed(context, '/join-room')
                  .then((_) => _loadRooms()),
            ),
            const SizedBox(height: 24),
            Text('My Rooms', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.redAccent))
            else if (_rooms.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('No rooms yet. Create or join one to get started.'),
              )
            else
              ..._rooms.map(
                (room) => Card(
                  child: ListTile(
                    title: Text(room.name),
                    subtitle: Text(
                      '${room.tournamentName} • ${room.memberCount}/${room.maxMembers} members • Code: ${room.inviteCode}',
                    ),
                    trailing: Chip(label: Text(room.status)),
                    onTap: () => _openRoom(room),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
