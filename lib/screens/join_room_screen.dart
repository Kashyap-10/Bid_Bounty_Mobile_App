import 'package:flutter/material.dart';
import '../services/appwrite_service.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _codeCtrl = TextEditingController();
  final _teamCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _join() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final roomId = await AppwriteService.instance.joinRoom(
        inviteCode: _codeCtrl.text.trim(),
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
      appBar: AppBar(title: const Text('Join Room')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: _codeCtrl, decoration: const InputDecoration(labelText: 'Invite Code')),
            TextField(controller: _teamCtrl, decoration: const InputDecoration(labelText: 'Unique Team Name')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _join,
              child: const Text('Join Lobby'),
            ),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ),
      ),
    );
  }
}
