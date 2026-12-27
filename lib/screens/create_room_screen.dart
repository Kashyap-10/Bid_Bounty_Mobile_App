import 'package:flutter/material.dart';
import '../services/appwrite_service.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _nameCtrl = TextEditingController();
  final _tournCtrl = TextEditingController();
  final _teamCtrl = TextEditingController();
  final _membersCtrl = TextEditingController(text: '6');
  final _walletCtrl = TextEditingController(text: '100');
  final _squadCtrl = TextEditingController(text: '5');
  bool _loading = false;
  String? _error;

  Future<void> _create() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final roomId = await AppwriteService.instance.createRoom(
        name: _nameCtrl.text.trim(),
        tournamentId: _tournCtrl.text.trim(),
        maxMembers: int.parse(_membersCtrl.text),
        wallet: int.parse(_walletCtrl.text),
        squadSize: int.parse(_squadCtrl.text),
        teamName: _teamCtrl.text.trim(),
      );
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/lobby', arguments: roomId);
      }
    } catch (e) {
      setState(() => _error = e.toString());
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
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Room Name')),
          TextField(controller: _tournCtrl, decoration: const InputDecoration(labelText: 'Tournament ID')),
          TextField(controller: _teamCtrl, decoration: const InputDecoration(labelText: 'Your Team Name')),
          TextField(controller: _membersCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Members')),
          TextField(controller: _walletCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Wallet per Member')),
          TextField(controller: _squadCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Squad Size')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _create,
            child: const Text('Create Room'),
          ),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ],
      ),
    );
  }
}
