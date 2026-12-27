import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../../tournaments/data/models/tournament_models.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _nameCtrl = TextEditingController();
  final _teamCtrl = TextEditingController();
  final _membersCtrl = TextEditingController(text: '6');
  final _walletCtrl = TextEditingController(text: '1000');
  final _squadCtrl = TextEditingController(text: '11');

  List<TournamentModel> _tournaments = const [];
  int? _selectedTournamentId;
  bool _loadingTournaments = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTournaments();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _teamCtrl.dispose();
    _membersCtrl.dispose();
    _walletCtrl.dispose();
    _squadCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTournaments() async {
    try {
      final list =
          await ServiceLocator.tournamentRepository.listActiveTournaments();
      if (!mounted) return;
      setState(() {
        _tournaments = list;
        _selectedTournamentId = list.isNotEmpty ? list.first.id : null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingTournaments = false);
    }
  }

  Future<void> _create() async {
    final tournamentId = _selectedTournamentId;
    if (tournamentId == null) {
      setState(() => _error = 'Please select an active tournament.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await ServiceLocator.roomRepository.createRoom(
        tournamentId: tournamentId,
        name: _nameCtrl.text,
        maxMembers: int.tryParse(_membersCtrl.text.trim()) ?? 6,
        wallet: int.tryParse(_walletCtrl.text.trim()) ?? 1000,
        squadSize: int.tryParse(_squadCtrl.text.trim()) ?? 11,
        teamName: _teamCtrl.text,
      );
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/lobby', arguments: room.id);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Room')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loadingTournaments)
            const LinearProgressIndicator()
          else
            DropdownButtonFormField<int>(
              initialValue: _selectedTournamentId,
              decoration: const InputDecoration(labelText: 'Tournament'),
              items: _tournaments
                  .map(
                    (t) => DropdownMenuItem<int>(
                      value: t.id,
                      child: Text('${t.name} (${t.playerCount} players)'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedTournamentId = v),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Room Name'),
          ),
          TextField(
            controller: _teamCtrl,
            decoration: const InputDecoration(labelText: 'Your Team Name'),
          ),
          TextField(
            controller: _membersCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Max Members (2–20)'),
          ),
          TextField(
            controller: _walletCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Wallet per Member'),
          ),
          TextField(
            controller: _squadCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Squad Size (1–30)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _create,
            child: const Text('Create Room'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ],
      ),
    );
  }
}
