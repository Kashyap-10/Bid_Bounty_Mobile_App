import 'dart:async';
import 'dart:io';
import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/network/ws_client.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';
import '../../data/models/room_models.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  late final AuctionWsClient _ws;
  StreamSubscription<Map<String, dynamic>>? _sub;
  AuctionSnapshotModel? _snapshot;
  int? _roomId;
  String? _error;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _ws = ServiceLocator.createAuctionWsClient();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    final parsedId = arg is int ? arg : int.tryParse(arg?.toString() ?? '');
    if (parsedId != null && _roomId == null) {
      _roomId = parsedId;
      _connect(parsedId);
    }
  }

  Future<void> _connect(int roomId) async {
    final token = await ServiceLocator.authRepository.getAccessToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      }
      return;
    }

    _sub = _ws.events.listen((event) {
      if (!mounted) return;
      switch (event['type']) {
        case 'SNAPSHOT':
          setState(() {
            _snapshot = AuctionSnapshotModel.fromJson(event);
            _error = null;
          });
          if (_snapshot?.status == 'LIVE' || _snapshot?.status == 'PAUSED') {
            Navigator.pushReplacementNamed(
              context,
              '/auction',
              arguments: _roomId,
            );
          }
          break;
        case 'MEMBER_JOINED':
        case 'MEMBER_LEFT':
        case 'MEMBER_REMOVED':
        case 'MEMBERS_UPDATED':
          _applyMemberUpdate(event);
          break;
        case 'LOT_OPENED':
          Navigator.pushReplacementNamed(
            context,
            '/auction',
            arguments: _roomId,
          );
          break;
        case 'AUTH_FAILED':
        case 'ERROR':
          setState(() {
            _starting = false;
            _error = event['message']?.toString();
          });
          break;
        case 'DISCONNECTED':
          if (_starting) {
            setState(() => _starting = false);
          }
          break;
        default:
          // Handle any custom event that carries a full updated `members` list.
          if (event['members'] is List && _snapshot != null) {
            _applyMemberUpdate(event);
          }
          break;
      }
    });

    _ws.connect(roomId: roomId, accessToken: token);
  }

  void _applyMemberUpdate(Map<String, dynamic> event) {
    final snap = _snapshot;
    if (snap == null) return;

    final rawMembers = event['members'];
    if (rawMembers is List) {
      final updated = rawMembers
          .whereType<Map>()
          .map((e) => RoomMemberModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      setState(() => _snapshot = snap.copyWith(members: updated));
      return;
    }

    final type = event['type'];
    if (type == 'MEMBER_JOINED' && event['member'] is Map) {
      final joined = RoomMemberModel.fromJson(
        Map<String, dynamic>.from(event['member'] as Map),
      );
      final updated = [
        ...snap.members.where((m) => m.id != joined.id),
        joined,
      ];
      setState(() => _snapshot = snap.copyWith(members: updated));
    } else if (type == 'MEMBER_LEFT' || type == 'MEMBER_REMOVED') {
      final removedId = (event['memberId'] as num?)?.toInt();
      if (removedId != null) {
        final updated =
            snap.members.where((m) => m.id != removedId).toList();
        setState(() => _snapshot = snap.copyWith(members: updated));
      }
    }
  }

  void _startAuction() {
    if (_starting) return;
    setState(() {
      _starting = true;
      _error = null;
    });
    _ws.startAuction();
  }

  void _copyInviteCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    GyDynamicToast.show(
      context,
      title: 'Invite code copied: $code',
      tone: GyTone.success,
    );
  }

  Future<void> _removeMember(int memberId) async {
    final roomId = _roomId;
    if (roomId == null) return;
    try {
      await ServiceLocator.roomRepository.removeMember(
        roomId: roomId,
        memberId: memberId,
      );
      if (mounted) {
        GyDynamicToast.show(
          context,
          title: 'Member removed from lobby',
          tone: GyTone.success,
        );
      }
    } catch (e) {
      if (mounted) {
        GyDynamicToast.show(
          context,
          title: e.toString(),
          tone: GyTone.error,
        );
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ws.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final snap = _snapshot;

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: !Platform.isIOS,
        child: snap == null
            ? Center(
                child: _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: t.danger),
                        ),
                      )
                    : const GyRingLoader(),
              )
            : Column(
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                snap.name,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: t.textPrimary,
                                ),
                              ),
                              Text(
                                'Tournament #${snap.tournamentId} • Lobby',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: t.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GyIconButton(
                          icon: FlowbiteOutlineIcons.dots_vertical,
                          shape: GyIconButtonShape.circle,
                          variant: GyIconButtonVariant.outlined,
                          size: GyIconButtonSize.sm,
                          onPressed: () => _copyInviteCode(snap.inviteCode),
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
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Invite Code',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: t.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Friends enter this code to join',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: t.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  PillTag(
                                    label: 'OPEN',
                                    background: t.primarySoft,
                                    foreground: t.onPrimarySoft,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  color: t.surfaceMuted,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: t.border),
                                ),
                                child: Text(
                                  snap.inviteCode,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: t.primaryPressed,
                                    letterSpacing: 3,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: GyButton(
                                      label: 'Copy',
                                      variant: GyButtonVariant.outlined,
                                      leading: const Icon(
                                        FlowbiteOutlineIcons.copy,
                                        size: 16,
                                      ),
                                      onPressed: () =>
                                          _copyInviteCode(snap.inviteCode),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: GyButton(
                                      label: 'Share',
                                      leading: Icon(
                                        FlowbiteOutlineIcons.share_nodes,
                                        size: 16,
                                        color: t.onPrimary,
                                      ),
                                      onPressed: () =>
                                          _copyInviteCode(snap.inviteCode),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Room Rules',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _RuleTile(
                                label: 'WALLET',
                                value: '₹${snap.wallet}',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _RuleTile(
                                label: 'SQUAD SIZE',
                                value: '${snap.squadSize} players',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Expanded(
                              child: _RuleTile(
                                label: 'BID TIMER',
                                value: '10s',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _RuleTile(
                                label: 'MEMBERS',
                                value:
                                    '${snap.members.length} / ${snap.maxMembers}',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Joined Members',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: t.textPrimary,
                              ),
                            ),
                            Text(
                              '${snap.members.length} ready',
                              style: TextStyle(
                                fontSize: 12,
                                color: t.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        GyCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < snap.members.length; i++) ...[
                                _MemberRow(
                                  member: snap.members[i],
                                  canRemove: snap.isCreator &&
                                      !snap.members[i].creator,
                                  onRemove: () =>
                                      _removeMember(snap.members[i].id),
                                ),
                                if (i < snap.members.length - 1)
                                  const GyDivider(),
                              ],
                            ],
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(color: t.danger),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: BoxDecoration(
                      color: t.background,
                      border: Border(top: BorderSide(color: t.border)),
                    ),
                    child: snap.isCreator
                        ? GyButton(
                            label: _starting
                                ? 'Starting Auction...'
                                : 'Start Auction',
                            size: GyButtonSize.lg,
                            expand: true,
                            loading: _starting,
                            leading: Icon(
                              FlowbiteOutlineIcons.play,
                              size: 18,
                              color: t.onPrimary,
                            ),
                            enabled: snap.members.length >= 2 && !_starting,
                            onPressed: _startAuction,
                          )
                        : Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: t.surfaceMuted,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'Waiting for creator to start the auction...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: t.textSecondary,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
      ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return GyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: t.textSecondary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: t.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.canRemove,
    required this.onRemove,
  });

  final RoomMemberModel member;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          GyAvatar(
            initials: initialsFrom(member.displayName),
            size: GyAvatarSize.md,
            backgroundColor: member.creator ? t.primary : t.surfaceMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.teamName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: t.textPrimary,
                        ),
                      ),
                    ),
                    if (member.creator) ...[
                      const SizedBox(width: 6),
                      PillTag(
                        label: 'CREATOR',
                        background: t.catS.background,
                        foreground: t.catS.foreground,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${member.displayName} • ₹${member.balance}',
                  style: TextStyle(
                    fontSize: 12,
                    color: t.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (canRemove)
            GyIconButton(
              icon: FlowbiteOutlineIcons.remove_user,
              shape: GyIconButtonShape.circle,
              variant: GyIconButtonVariant.outlined,
              size: GyIconButtonSize.sm,
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}
