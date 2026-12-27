import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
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

  TournamentModel? get _selectedTournament {
    for (final t in _tournaments) {
      if (t.id == _selectedTournamentId) return t;
    }
    return null;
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
    final selected = _selectedTournament;

    return Scaffold(
      backgroundColor: BidBountyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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
                  const Text(
                    'Create Room',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: BidBountyTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  GyCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_loadingTournaments)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: GySkeleton(height: 48, radius: 14),
                          )
                        else ...[
                          DropdownButtonFormField<int>(
                            initialValue: _selectedTournamentId,
                            decoration: InputDecoration(
                              labelText: 'Tournament',
                              filled: true,
                              fillColor: BidBountyTheme.raised,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: BidBountyTheme.hairline,
                                ),
                              ),
                            ),
                            items: _tournaments
                                .map(
                                  (t) => DropdownMenuItem<int>(
                                    value: t.id,
                                    child: Text(
                                      '${t.name} (${t.playerCount} players)',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedTournamentId = v),
                          ),
                          if (selected != null &&
                              selected.categories.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: selected.categories
                                  .map(
                                    (c) => PillTag(
                                      label: '${c.code}: ₹${c.basePrice}',
                                      background: BidBountyTheme.raised,
                                      foreground: BidBountyTheme.inkSecondary,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                        const SizedBox(height: 14),
                        GyTextField(
                          controller: _nameCtrl,
                          label: 'Room Name',
                          hint: 'Office League',
                          maxLength: 100,
                        ),
                        const SizedBox(height: 12),
                        GyTextField(
                          controller: _teamCtrl,
                          label: 'Your Team Name',
                          hint: 'Mumbai Strikers',
                          maxLength: 60,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GyTextField(
                                controller: _membersCtrl,
                                label: 'Max Members',
                                hint: '2–20',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GyTextField(
                                controller: _squadCtrl,
                                label: 'Squad Size',
                                hint: '1–30',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        GyTextField(
                          controller: _walletCtrl,
                          label: 'Wallet per Member',
                          hint: '1000',
                          helper: selected != null
                              ? 'Must be ≥ squadSize × ₹${selected.lowestBasePrice}'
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
              decoration: const BoxDecoration(
                color: BidBountyTheme.surface,
                border: Border(
                  top: BorderSide(color: BidBountyTheme.hairline),
                ),
              ),
              child: GyButton(
                label: 'Create Room',
                size: GyButtonSize.lg,
                expand: true,
                loading: _loading,
                onPressed: _create,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
