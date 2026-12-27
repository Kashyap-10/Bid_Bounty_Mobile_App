import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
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
                    'Standings',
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
              child: _loading
                  ? const Center(child: GyRingLoader())
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            style: const TextStyle(color: BidBountyTheme.crimson),
                          ),
                        )
                      : _standings.isEmpty
                          ? const Center(
                              child: Text(
                                'No published matches yet.',
                                style: TextStyle(
                                  color: BidBountyTheme.inkSecondary,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _standings.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final s = _standings[i];
                                final isTop = s.rank == 1;
                                return GyCard(
                                  padding: const EdgeInsets.all(14),
                                  selected: isTop,
                                  child: Row(
                                    children: [
                                      GyAvatar(
                                        initials: '#${s.rank}',
                                        size: GyAvatarSize.md,
                                        backgroundColor: isTop
                                            ? BidBountyTheme.emerald
                                            : BidBountyTheme.raised,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s.teamName,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: BidBountyTheme.ink,
                                              ),
                                            ),
                                            Text(
                                              'Best player: ${s.highestPlayerTotal} • Bal ₹${s.balance}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color:
                                                    BidBountyTheme.inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${s.total} pts',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: BidBountyTheme.emerald,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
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
