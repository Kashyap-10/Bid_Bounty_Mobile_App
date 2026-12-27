class PlayerSnapshot {
  final String playerId;
  final String name;
  final String realTeam;
  final String role;
  final String category;

  PlayerSnapshot({
    required this.playerId,
    required this.name,
    required this.realTeam,
    required this.role,
    required this.category,
  });

  factory PlayerSnapshot.fromJson(Map<String, dynamic> json) {
    return PlayerSnapshot(
      playerId: json['playerId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      realTeam: json['realTeam'] as String? ?? '',
      role: json['role'] as String? ?? '',
      category: json['category'] as String? ?? '',
    );
  }
}

class MemberState {
  final String memberId;
  final String userId;
  final String teamName;
  final int balance;
  final int squadCount;
  final bool isCreator;
  final bool connected;

  MemberState({
    required this.memberId,
    required this.userId,
    required this.teamName,
    required this.balance,
    required this.squadCount,
    required this.isCreator,
    required this.connected,
  });

  factory MemberState.fromJson(Map<String, dynamic> json) {
    return MemberState(
      memberId: json['memberId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      teamName: json['teamName'] as String? ?? '',
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      squadCount: (json['squadCount'] as num?)?.toInt() ?? 0,
      isCreator: json['isCreator'] as bool? ?? false,
      connected: json['connected'] as bool? ?? false,
    );
  }
}

class LotState {
  final String lotId;
  final PlayerSnapshot player;
  final int round;
  final String status;
  final int basePrice;
  final int increment;
  final int? currentBid;
  final String? highestBidderId;
  final String? highestBidderTeam;
  final int? endsAt;

  LotState({
    required this.lotId,
    required this.player,
    required this.round,
    required this.status,
    required this.basePrice,
    required this.increment,
    this.currentBid,
    this.highestBidderId,
    this.highestBidderTeam,
    this.endsAt,
  });

  factory LotState.fromJson(Map<String, dynamic> json) {
    return LotState(
      lotId: json['lotId'] as String? ?? '',
      player: PlayerSnapshot.fromJson(json['player'] as Map<String, dynamic>),
      round: (json['round'] as num?)?.toInt() ?? 1,
      status: json['status'] as String? ?? 'pending',
      basePrice: (json['basePrice'] as num?)?.toInt() ?? 0,
      increment: (json['increment'] as num?)?.toInt() ?? 1,
      currentBid: (json['currentBid'] as num?)?.toInt(),
      highestBidderId: json['highestBidderId'] as String?,
      highestBidderTeam: json['highestBidderTeam'] as String?,
      endsAt: (json['endsAt'] as num?)?.toInt(),
    );
  }
}

class RoomSnapshot {
  final String roomId;
  final String name;
  final String status;
  final int squadSize;
  final int lowestBasePrice;
  final int round;
  final List<MemberState> members;
  final LotState? currentLot;

  RoomSnapshot({
    required this.roomId,
    required this.name,
    required this.status,
    required this.squadSize,
    required this.lowestBasePrice,
    required this.round,
    required this.members,
    this.currentLot,
  });

  factory RoomSnapshot.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? [];
    final rawLot = json['currentLot'] as Map<String, dynamic>?;
    return RoomSnapshot(
      roomId: json['roomId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? 'waiting',
      squadSize: (json['squadSize'] as num?)?.toInt() ?? 0,
      lowestBasePrice: (json['lowestBasePrice'] as num?)?.toInt() ?? 1,
      round: (json['round'] as num?)?.toInt() ?? 1,
      members: rawMembers
          .map((m) => MemberState.fromJson(m as Map<String, dynamic>))
          .toList(),
      currentLot: rawLot != null ? LotState.fromJson(rawLot) : null,
    );
  }
}
