import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';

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

  @override
  void dispose() {
    _codeCtrl.dispose();
    _teamCtrl.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await ServiceLocator.roomRepository.joinRoom(
        inviteCode: _codeCtrl.text,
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
      backgroundColor: BidBountyTheme.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            children: [
              Row(
                children: [
                  GyIconButton(
                    icon: FlowbiteOutlineIcons.arrow_left,
                    shape: GyIconButtonShape.circle,
                    variant: GyIconButtonVariant.outlined,
                    size: GyIconButtonSize.sm,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Join Room',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: BidBountyTheme.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GyCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Enter invite code',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: BidBountyTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ask the room creator for the 8-character code.',
                      style: TextStyle(
                        fontSize: 13,
                        color: BidBountyTheme.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    GyTextField(
                      controller: _codeCtrl,
                      label: 'Invite Code',
                      hint: 'AB12CD34',
                      maxLength: 16,
                    ),
                    const SizedBox(height: 14),
                    GyTextField(
                      controller: _teamCtrl,
                      label: 'Unique Team Name',
                      hint: 'Chennai Titans',
                      maxLength: 60,
                      error: _error,
                      onSubmitted: (_) => _join(),
                    ),
                    const SizedBox(height: 18),
                    GyButton(
                      label: 'Join Lobby',
                      size: GyButtonSize.lg,
                      expand: true,
                      loading: _loading,
                      onPressed: _join,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
