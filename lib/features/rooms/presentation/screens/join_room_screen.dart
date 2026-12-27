import 'dart:io';

import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../bloc/rooms_cubit.dart';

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
    if (_codeCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter an invite code.');
      return;
    }
    if (_teamCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a unique team name.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await context.read<RoomsCubit>().joinRoom(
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
    final t = BidBountyTheme.of(context);

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: !Platform.isIOS,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Row(
                children: [
                  GyIconButton(
                    icon: FlowbiteOutlineIcons.arrow_left,
                    shape: GyIconButtonShape.circle,
                    variant: GyIconButtonVariant.outlined,
                    size: GyIconButtonSize.sm,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Join Room',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: t.textPrimary,
                        ),
                      ),
                      Text(
                        'Enter a friend\'s lobby code',
                        style: TextStyle(
                          fontSize: 12,
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  GyCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invite Code',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: t.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: t.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: t.border),
                          ),
                          child: TextField(
                            controller: _codeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            textAlign: TextAlign.center,
                            maxLength: 16,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: t.primaryPressed,
                              letterSpacing: 3,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                            decoration: InputDecoration(
                              hintText: 'AB12CD34',
                              hintStyle: TextStyle(
                                color: t.textSecondary,
                                letterSpacing: 3,
                              ),
                              counterText: '',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ask the room creator for the 8-character invite code.',
                          style: TextStyle(
                            fontSize: 12,
                            color: t.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        GyTextField(
                          controller: _teamCtrl,
                          label: 'Unique Team Name',
                          hint: 'Chennai Titans',
                          helper: 'Must be unique inside this auction room.',
                          maxLength: 60,
                          error: _error,
                          onSubmitted: (_) => _join(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: t.background,
                border: Border(top: BorderSide(color: t.border)),
              ),
              child: GyButton(
                label: 'Join Lobby',
                size: GyButtonSize.lg,
                expand: true,
                loading: _loading,
                onPressed: _join,
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
