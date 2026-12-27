import 'dart:io';

import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../../tournaments/data/models/tournament_models.dart';
import '../../../tournaments/presentation/bloc/tournaments_cubit.dart';
import '../bloc/rooms_cubit.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _nameCtrl = TextEditingController();
  final _teamCtrl = TextEditingController();
  final _walletCtrl = TextEditingController(text: '1000');

  int _maxMembers = 8;
  int _squadSize = 11;

  int? _selectedTournamentId;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final tournamentsCubit = context.read<TournamentsCubit>();
    tournamentsCubit.loadIfNeeded();
    if (tournamentsCubit.state.tournaments.isNotEmpty) {
      _selectedTournamentId = tournamentsCubit.state.tournaments.first.id;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _teamCtrl.dispose();
    _walletCtrl.dispose();
    super.dispose();
  }

  TournamentModel? _resolveSelected(List<TournamentModel> list) {
    if (list.isEmpty) return null;
    for (final t in list) {
      if (t.id == _selectedTournamentId) return t;
    }
    return list.first;
  }

  Future<void> _create(TournamentModel? selected) async {
    final tournamentId = selected?.id;
    if (tournamentId == null) {
      setState(() => _error = 'Please select an active tournament.');
      return;
    }
    final wallet = int.tryParse(_walletCtrl.text.trim()) ?? 0;
    if (wallet <= 0) {
      setState(() => _error = 'Enter a valid positive wallet amount.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await context.read<RoomsCubit>().createRoom(
            tournamentId: tournamentId,
            name: _nameCtrl.text,
            maxMembers: _maxMembers,
            wallet: wallet,
            squadSize: _squadSize,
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
    final tournamentsState = context.watch<TournamentsCubit>().state;
    final tournaments = tournamentsState.tournaments;
    final selected = _resolveSelected(tournaments);
    final loadingTournaments = tournamentsState.loading && tournaments.isEmpty;
    final minWallet =
        selected != null ? _squadSize * selected.lowestBasePrice : null;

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
                        'Create Room',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: t.textPrimary,
                        ),
                      ),
                      Text(
                        'Rules freeze once created',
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  GyCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tournament',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: t.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (loadingTournaments)
                          const GySkeleton(height: 48, radius: 14)
                        else ...[
                          DropdownButtonFormField<int>(
                            initialValue: selected?.id,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              filled: true,
                              fillColor: t.surfaceMuted,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: t.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: t.primary),
                              ),
                            ),
                            items: tournaments
                                .map(
                                  (tour) => DropdownMenuItem<int>(
                                    value: tour.id,
                                    child: Text(
                                      '${tour.name} • ${tour.playerCount} players',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: t.textPrimary,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedTournamentId = v),
                          ),
                          if (selected != null &&
                              selected.categories.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              'CATEGORY BASE PRICES',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: t.textSecondary,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: selected.categories.map((c) {
                                final pair = t.categoryColors(c.code);
                                return PillTag(
                                  label: '${c.code}: ₹${c.basePrice}',
                                  background: pair.background,
                                  foreground: pair.foreground,
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GyCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GyTextField(
                          controller: _nameCtrl,
                          label: 'Room Name',
                          hint: 'Office League',
                          maxLength: 100,
                        ),
                        const SizedBox(height: 14),
                        GyTextField(
                          controller: _teamCtrl,
                          label: 'Your Team Name',
                          hint: 'Mumbai Strikers',
                          maxLength: 60,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GyCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StepperBox(
                                label: 'MAX MEMBERS (2-20)',
                                value: _maxMembers,
                                min: 2,
                                max: 20,
                                onChanged: (v) =>
                                    setState(() => _maxMembers = v),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StepperBox(
                                label: 'SQUAD SIZE (1-30)',
                                value: _squadSize,
                                min: 1,
                                max: 30,
                                onChanged: (v) =>
                                    setState(() => _squadSize = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        GyTextField(
                          controller: _walletCtrl,
                          label: 'Wallet per Member',
                          hint: '1000',
                          prefix: Text(
                            '₹',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: t.textSecondary,
                            ),
                          ),
                          helper: minWallet != null
                              ? 'Min required: squadSize × lowestBasePrice (₹$minWallet)'
                              : null,
                          error: _error,
                          keyboardType: TextInputType.number,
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
                label: 'Create Room',
                size: GyButtonSize.lg,
                expand: true,
                loading: _loading,
                onPressed: () => _create(selected),
              ),
            ),

            const SizedBox(height: 20,)
          ],
        ),
      ),
    );
  }
}

class _StepperBox extends StatelessWidget {
  const _StepperBox({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: t.textSecondary,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: t.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GyIconButton(
                icon: FlowbiteOutlineIcons.minus,
                shape: GyIconButtonShape.circle,
                variant: GyIconButtonVariant.outlined,
                size: GyIconButtonSize.sm,
                enabled: value > min,
                onPressed: () => onChanged(value - 1),
              ),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              GyIconButton(
                icon: FlowbiteOutlineIcons.plus,
                shape: GyIconButtonShape.circle,
                variant: GyIconButtonVariant.outlined,
                size: GyIconButtonSize.sm,
                enabled: value < max,
                onPressed: () => onChanged(value + 1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
