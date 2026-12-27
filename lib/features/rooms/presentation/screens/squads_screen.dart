import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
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
                  const Expanded(
                    child: Text(
                      'Squads',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: BidBountyTheme.ink,
                      ),
                    ),
                  ),
                  GyIconButton(
                    icon: FlowbiteOutlineIcons.chart,
                    shape: GyIconButtonShape.circle,
                    variant: GyIconButtonVariant.outlined,
                    size: GyIconButtonSize.sm,
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/leaderboard',
                      arguments: _roomId,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: GyRingLoader())
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            style: const TextStyle(color: BidBountyTheme.crimson),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _squads.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            final squad = _squads[i];
                            return GyCard(
                              padding: EdgeInsets.zero,
                              child: ExpansionTile(
                                title: Text(
                                  squad.teamName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: BidBountyTheme.ink,
                                  ),
                                ),
                                subtitle: Text(
                                  '${squad.squadCount}/${squad.squadSize} • Bal ₹${squad.balance} • Spent ₹${squad.spent}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: BidBountyTheme.inkSecondary,
                                  ),
                                ),
                                children: squad.players.isEmpty
                                    ? const [
                                        Padding(
                                          padding: EdgeInsets.all(16),
                                          child: Text(
                                            'No players bought yet.',
                                            style: TextStyle(
                                              color: BidBountyTheme.inkFaint,
                                            ),
                                          ),
                                        ),
                                      ]
                                    : squad.players
                                        .map(
                                          (p) => ListTile(
                                            title: Text(
                                              p.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: BidBountyTheme.ink,
                                              ),
                                            ),
                                            subtitle: Row(
                                              children: [
                                                Text(p.realTeam),
                                                const SizedBox(width: 6),
                                                PillTag(
                                                  label: p.role,
                                                  background:
                                                      BidBountyTheme.indigoTint,
                                                  foreground:
                                                      BidBountyTheme.indigo,
                                                ),
                                              ],
                                            ),
                                            trailing: Text(
                                              '₹${p.price}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: BidBountyTheme.emerald,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
