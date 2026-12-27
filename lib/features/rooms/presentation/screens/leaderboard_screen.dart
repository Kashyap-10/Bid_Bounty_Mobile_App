import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../data/models/room_models.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<StandingViewModel> _standings = const [];
  int? _roomId;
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
      if (mounted) setState(() => _standings = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Standings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _standings.length,
                  itemBuilder: (_, i) {
                    final s = _standings[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(child: Text('#${s.rank}')),
                        title: Text(s.teamName),
                        subtitle: Text(
                          'Highest Player: ${s.highestPlayerTotal} • Balance: ${s.balance}',
                        ),
                        trailing: Text(
                          '${s.total} pts',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
