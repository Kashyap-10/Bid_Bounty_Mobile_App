import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../data/models/room_models.dart';

class SquadsScreen extends StatefulWidget {
  const SquadsScreen({super.key});

  @override
  State<SquadsScreen> createState() => _SquadsScreenState();
}

class _SquadsScreenState extends State<SquadsScreen> {
  List<SquadViewModel> _squads = const [];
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
      if (mounted) setState(() => _squads = squads);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Squads')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _squads.length,
                  itemBuilder: (_, i) {
                    final squad = _squads[i];
                    return Card(
                      child: ExpansionTile(
                        title: Text(squad.teamName),
                        subtitle: Text(
                          '${squad.squadCount}/${squad.squadSize} players • Balance: ${squad.balance} • Spent: ${squad.spent}',
                        ),
                        children: squad.players
                            .map(
                              (p) => ListTile(
                                title: Text(p.name),
                                subtitle: Text('${p.realTeam} • ${p.role} • Cat ${p.categoryCode}'),
                                trailing: Text('${p.price}'),
                              ),
                            )
                            .toList(),
                      ),
                    );
                  },
                ),
    );
  }
}
