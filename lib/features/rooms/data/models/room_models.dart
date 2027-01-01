class ScoringRules {
  const ScoringRules({
    required this.run,
    required this.fourBonus,
    required this.sixBonus,
    required this.wicket,
    required this.maiden,
    required this.catchPoints,
    required this.stumping,
    required this.runOut,
  });

  final int run;
  final int fourBonus;
  final int sixBonus;
  final int wicket;
  final int maiden;
  final int catchPoints;
  final int stumping;
  final int runOut;

  factory ScoringRules.fromJson(Map<String, dynamic> json) {
    return ScoringRules(
      run: (json['run'] as num?)?.toInt() ?? 0,
      fourBonus: (json['fourBonus'] as num?)?.toInt() ?? 0,
      sixBonus: (json['sixBonus'] as num?)?.toInt() ?? 0,
      wicket: (json['wicket'] as num?)?.toInt() ?? 0,
      maiden: (json['maiden'] as num?)?.toInt() ?? 0,
      catchPoints: (json['catchPoints'] as num?)?.toInt() ?? 0,
      stumping: (json['stumping'] as num?)?.toInt() ?? 0,
      runOut: (json['runOut'] as num?)?.toInt() ?? 0,
    );
  }
}

class RoomRules {
  const RoomRules({
    required this.bidSeconds,
    required this.lastRoundEnabled,
    required this.lowestBasePrice,
    required this.scoring,
  });

  final int bidSeconds;
  final bool lastRoundEnabled;
  final int lowestBasePrice;
  final ScoringRules scoring;

  factory RoomRules.fromJson(Map<String, dynamic> json) {
    return RoomRules(
      bidSeconds: (json['bidSeconds'] as num?)?.toInt() ?? 10,
      lastRoundEnabled: json['lastRoundEnabled'] as bool? ?? true,
      lowestBasePrice: (json['lowestBasePrice'] as num?)?.toInt() ?? 1,
      scoring: ScoringRules.fromJson(
        Map<String, dynamic>.from(json['scoring'] as Map? ?? const {}),
      ),
    );
  }
}

class RoomMemberModel {
  const RoomMemberModel({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.teamName,
    required this.balance,
    required this.squadCount,
    required this.creator,
  });

  final int id;
  final int userId;
  final String displayName;
  final String teamName;
  final int balance;
  final int squadCount;
  final bool creator;

  RoomMemberModel copyWith({
    int? balance,
    int? squadCount,
  }) {
    return RoomMemberModel(
      id: id,
      userId: userId,
      displayName: displayName,
      teamName: teamName,
      balance: balance ?? this.balance,
      squadCount: squadCount ?? this.squadCount,
      creator: creator,
    );
  }

  factory RoomMemberModel.fromJson(Map<String, dynamic> json) {
    return RoomMemberModel(
      id: (json['id'] as num?)?.toInt() ??
          (json['memberId'] as num?)?.toInt() ??
          0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      displayName: json['displayName']?.toString() ?? '',
      teamName: json['teamName']?.toString() ?? '',
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      squadCount: (json['squadCount'] as num?)?.toInt() ?? 0,
      creator: json['creator'] as bool? ?? false,
    );
  }
}

class RoomSummaryModel {
  const RoomSummaryModel({
    required this.id,
    required this.tournamentId,
    required this.tournamentName,
    required this.name,
    required this.inviteCode,
    required this.status,
    required this.maxMembers,
    required this.wallet,
    required this.squadSize,
    required this.memberCount,
    required this.myTeamName,
    required this.myBalance,
    this.auctionEndedAt,
  });

  final int id;
  final int tournamentId;
  final String tournamentName;
  final String name;
  final String inviteCode;
  final String status;
  final int maxMembers;
  final int wallet;
  final int squadSize;
  final int memberCount;
  final String myTeamName;
  final int myBalance;
  final DateTime? auctionEndedAt;

  factory RoomSummaryModel.fromJson(Map<String, dynamic> json) {
    return RoomSummaryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tournamentId: (json['tournamentId'] as num?)?.toInt() ?? 0,
      tournamentName: json['tournamentName']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      inviteCode: json['inviteCode']?.toString() ?? '',
      status: json['status']?.toString() ?? 'LOBBY',
      maxMembers: (json['maxMembers'] as num?)?.toInt() ?? 0,
      wallet: (json['wallet'] as num?)?.toInt() ?? 0,
      squadSize: (json['squadSize'] as num?)?.toInt() ?? 0,
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      myTeamName: json['myTeamName']?.toString() ?? '',
      myBalance: (json['myBalance'] as num?)?.toInt() ?? 0,
      auctionEndedAt: json['auctionEndedAt'] is String
          ? DateTime.tryParse(json['auctionEndedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tournamentId': tournamentId,
      'tournamentName': tournamentName,
      'name': name,
      'inviteCode': inviteCode,
      'status': status,
      'maxMembers': maxMembers,
      'wallet': wallet,
      'squadSize': squadSize,
      'memberCount': memberCount,
      'myTeamName': myTeamName,
      'myBalance': myBalance,
      if (auctionEndedAt != null)
        'auctionEndedAt': auctionEndedAt!.toIso8601String(),
    };
  }
}

class RoomDetailModel {
  const RoomDetailModel({
    required this.id,
    required this.tournamentId,
    required this.tournamentName,
    required this.creatorId,
    required this.name,
    required this.inviteCode,
    required this.maxMembers,
    required this.wallet,
    required this.squadSize,
    required this.status,
    required this.rules,
    required this.version,
    required this.members,
    this.auctionEndedAt,
  });

  final int id;
  final int tournamentId;
  final String tournamentName;
  final int creatorId;
  final String name;
  final String inviteCode;
  final int maxMembers;
  final int wallet;
  final int squadSize;
  final String status;
  final RoomRules rules;
  final int version;
  final List<RoomMemberModel> members;
  final DateTime? auctionEndedAt;

  factory RoomDetailModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    return RoomDetailModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tournamentId: (json['tournamentId'] as num?)?.toInt() ?? 0,
      tournamentName: json['tournamentName']?.toString() ?? '',
      creatorId: (json['creatorId'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      inviteCode: json['inviteCode']?.toString() ?? '',
      maxMembers: (json['maxMembers'] as num?)?.toInt() ?? 0,
      wallet: (json['wallet'] as num?)?.toInt() ?? 0,
      squadSize: (json['squadSize'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'LOBBY',
      rules: RoomRules.fromJson(
        Map<String, dynamic>.from(json['rules'] as Map? ?? const {}),
      ),
      version: (json['version'] as num?)?.toInt() ?? 0,
      members: rawMembers
          .whereType<Map>()
          .map((e) => RoomMemberModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      auctionEndedAt: json['auctionEndedAt'] is String
          ? DateTime.tryParse(json['auctionEndedAt'] as String)
          : null,
    );
  }
}

class SquadPlayerModel {
  const SquadPlayerModel({
    required this.lotId,
    required this.playerId,
    required this.name,
    required this.realTeam,
    required this.role,
    required this.categoryCode,
    required this.price,
    required this.round,
  });

  final int lotId;
  final int playerId;
  final String name;
  final String realTeam;
  final String role;
  final String categoryCode;
  final int price;
  final int round;

  factory SquadPlayerModel.fromJson(Map<String, dynamic> json) {
    return SquadPlayerModel(
      lotId: (json['lotId'] as num?)?.toInt() ?? 0,
      playerId: (json['playerId'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      realTeam: json['realTeam']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      categoryCode: json['categoryCode']?.toString() ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      round: (json['round'] as num?)?.toInt() ?? 1,
    );
  }
}

class SquadViewModel {
  const SquadViewModel({
    required this.memberId,
    required this.userId,
    required this.displayName,
    required this.teamName,
    required this.balance,
    required this.spent,
    required this.squadCount,
    required this.squadSize,
    required this.players,
  });

  final int memberId;
  final int userId;
  final String displayName;
  final String teamName;
  final int balance;
  final int spent;
  final int squadCount;
  final int squadSize;
  final List<SquadPlayerModel> players;

  factory SquadViewModel.fromJson(Map<String, dynamic> json) {
    final rawPlayers = json['players'] as List<dynamic>? ?? const [];
    return SquadViewModel(
      memberId: (json['memberId'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      displayName: json['displayName']?.toString() ?? '',
      teamName: json['teamName']?.toString() ?? '',
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      spent: (json['spent'] as num?)?.toInt() ?? 0,
      squadCount: (json['squadCount'] as num?)?.toInt() ?? 0,
      squadSize: (json['squadSize'] as num?)?.toInt() ?? 0,
      players: rawPlayers
          .whereType<Map>()
          .map((e) => SquadPlayerModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class StandingViewModel {
  const StandingViewModel({
    required this.rank,
    required this.memberId,
    required this.userId,
    required this.teamName,
    required this.displayName,
    required this.total,
    required this.highestPlayerTotal,
    required this.balance,
  });

  final int rank;
  final int memberId;
  final int userId;
  final String teamName;
  final String displayName;
  final int total;
  final int highestPlayerTotal;
  final int balance;

  factory StandingViewModel.fromJson(Map<String, dynamic> json) {
    return StandingViewModel(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      memberId: (json['memberId'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      teamName: json['teamName']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
      highestPlayerTotal: (json['highestPlayerTotal'] as num?)?.toInt() ?? 0,
      balance: (json['balance'] as num?)?.toInt() ?? 0,
    );
  }
}

class LotPlayerModel {
  const LotPlayerModel({
    required this.playerId,
    required this.name,
    required this.realTeam,
    required this.role,
    required this.categoryCode,
    required this.basePrice,
    required this.increment,
    this.photoUrl,
  });

  final int playerId;
  final String name;
  final String realTeam;
  final String role;
  final String categoryCode;
  final int basePrice;
  final int increment;
  final String? photoUrl;

  factory LotPlayerModel.fromJson(Map<String, dynamic> json) {
    return LotPlayerModel(
      playerId: (json['playerId'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      realTeam: json['realTeam']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      categoryCode: json['categoryCode']?.toString() ?? '',
      basePrice: (json['basePrice'] as num?)?.toInt() ?? 0,
      increment: (json['increment'] as num?)?.toInt() ?? 1,
      photoUrl: json['photoUrl']?.toString(),
    );
  }
}

class LotViewModel {
  const LotViewModel({
    required this.lotId,
    required this.playerId,
    required this.round,
    required this.position,
    required this.status,
    required this.player,
    this.leaderId,
    this.currentBid,
    this.price,
    this.endsAt,
    this.increment,
    this.nextMinimumBid,
    this.skippedMemberIds = const [],
    this.leaderTeamName,
  });

  final int lotId;
  final int playerId;
  final int round;
  final int position;
  final String status;
  final LotPlayerModel player;
  final int? leaderId;
  final int? currentBid;
  final int? price;
  final DateTime? endsAt;
  final int? increment;
  final int? nextMinimumBid;
  final List<int> skippedMemberIds;
  final String? leaderTeamName;

  int get effectiveIncrement => increment ?? player.increment;

  int get effectiveNextBid =>
      nextMinimumBid ??
      (currentBid == null
          ? player.basePrice
          : currentBid! + effectiveIncrement);

  LotViewModel copyWith({
    int? leaderId,
    int? currentBid,
    DateTime? endsAt,
    int? increment,
    int? nextMinimumBid,
    List<int>? skippedMemberIds,
    String? leaderTeamName,
  }) {
    return LotViewModel(
      lotId: lotId,
      playerId: playerId,
      round: round,
      position: position,
      status: status,
      player: player,
      leaderId: leaderId ?? this.leaderId,
      currentBid: currentBid ?? this.currentBid,
      price: price,
      endsAt: endsAt ?? this.endsAt,
      increment: increment ?? this.increment,
      nextMinimumBid: nextMinimumBid ?? this.nextMinimumBid,
      skippedMemberIds: skippedMemberIds ?? this.skippedMemberIds,
      leaderTeamName: leaderTeamName ?? this.leaderTeamName,
    );
  }

  factory LotViewModel.fromJson(Map<String, dynamic> json) {
    final rawSkipped = json['skippedMemberIds'] as List<dynamic>? ?? const [];
    return LotViewModel(
      lotId: (json['lotId'] as num?)?.toInt() ?? 0,
      playerId: (json['playerId'] as num?)?.toInt() ?? 0,
      round: (json['round'] as num?)?.toInt() ?? 1,
      position: (json['position'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'OPEN',
      player: LotPlayerModel.fromJson(
        Map<String, dynamic>.from(json['player'] as Map? ?? const {}),
      ),
      leaderId: (json['leaderId'] as num?)?.toInt(),
      currentBid: (json['currentBid'] as num?)?.toInt(),
      price: (json['price'] as num?)?.toInt(),
      endsAt: json['endsAt'] is String
          ? DateTime.tryParse(json['endsAt'] as String)
          : null,
      increment: (json['increment'] as num?)?.toInt(),
      nextMinimumBid: (json['nextMinimumBid'] as num?)?.toInt(),
      skippedMemberIds: rawSkipped
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(),
      leaderTeamName: json['leaderTeamName']?.toString() ??
          json['teamName']?.toString(),
    );
  }
}

class PoolPlayerModel {
  const PoolPlayerModel({
    required this.lotId,
    required this.playerId,
    required this.position,
    required this.name,
    required this.realTeam,
    required this.role,
    required this.categoryCode,
    required this.basePrice,
    required this.increment,
    required this.status,
    this.photoUrl,
    this.currentBid,
    this.price,
    this.leaderId,
    this.leaderTeamName,
  });

  final int lotId;
  final int playerId;
  final int position;
  final String name;
  final String realTeam;
  final String role;
  final String categoryCode;
  final int basePrice;
  final int increment;
  final String status;
  final String? photoUrl;
  final int? currentBid;
  final int? price;
  final int? leaderId;
  final String? leaderTeamName;

  PoolPlayerModel copyWith({
    String? status,
    int? currentBid,
    int? price,
    int? leaderId,
    String? leaderTeamName,
  }) {
    return PoolPlayerModel(
      lotId: lotId,
      playerId: playerId,
      position: position,
      name: name,
      realTeam: realTeam,
      role: role,
      categoryCode: categoryCode,
      basePrice: basePrice,
      increment: increment,
      status: status ?? this.status,
      photoUrl: photoUrl,
      currentBid: currentBid ?? this.currentBid,
      price: price ?? this.price,
      leaderId: leaderId ?? this.leaderId,
      leaderTeamName: leaderTeamName ?? this.leaderTeamName,
    );
  }

  factory PoolPlayerModel.fromJson(Map<String, dynamic> json) {
    return PoolPlayerModel(
      lotId: (json['lotId'] as num?)?.toInt() ?? 0,
      playerId: (json['playerId'] as num?)?.toInt() ?? 0,
      position: (json['position'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      realTeam: json['realTeam']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      categoryCode: json['categoryCode']?.toString() ?? '',
      basePrice: (json['basePrice'] as num?)?.toInt() ?? 0,
      increment: (json['increment'] as num?)?.toInt() ?? 1,
      status: json['status']?.toString() ?? 'PENDING',
      photoUrl: json['photoUrl']?.toString(),
      currentBid: (json['currentBid'] as num?)?.toInt(),
      price: (json['price'] as num?)?.toInt(),
      leaderId: (json['leaderId'] as num?)?.toInt(),
      leaderTeamName: json['leaderTeamName']?.toString(),
    );
  }
}

class RoomPoolModel {
  const RoomPoolModel({
    required this.roomId,
    required this.roomStatus,
    required this.round,
    required this.categoryCode,
    required this.totalPlayers,
    required this.soldCount,
    required this.unsoldCount,
    required this.remainingCount,
    required this.players,
    this.currentLotId,
  });

  final int roomId;
  final String roomStatus;
  final int round;
  final String categoryCode;
  final int? currentLotId;
  final int totalPlayers;
  final int soldCount;
  final int unsoldCount;
  final int remainingCount;
  final List<PoolPlayerModel> players;

  RoomPoolModel copyWith({
    int? currentLotId,
    int? soldCount,
    int? unsoldCount,
    int? remainingCount,
    List<PoolPlayerModel>? players,
  }) {
    return RoomPoolModel(
      roomId: roomId,
      roomStatus: roomStatus,
      round: round,
      categoryCode: categoryCode,
      currentLotId: currentLotId ?? this.currentLotId,
      totalPlayers: totalPlayers,
      soldCount: soldCount ?? this.soldCount,
      unsoldCount: unsoldCount ?? this.unsoldCount,
      remainingCount: remainingCount ?? this.remainingCount,
      players: players ?? this.players,
    );
  }

  factory RoomPoolModel.fromJson(Map<String, dynamic> json) {
    final rawPlayers = json['players'] as List<dynamic>? ?? const [];
    return RoomPoolModel(
      roomId: (json['roomId'] as num?)?.toInt() ?? 0,
      roomStatus: json['roomStatus']?.toString() ?? 'LOBBY',
      round: (json['round'] as num?)?.toInt() ?? 1,
      categoryCode: json['categoryCode']?.toString() ?? '',
      currentLotId: (json['currentLotId'] as num?)?.toInt(),
      totalPlayers: (json['totalPlayers'] as num?)?.toInt() ?? 0,
      soldCount: (json['soldCount'] as num?)?.toInt() ?? 0,
      unsoldCount: (json['unsoldCount'] as num?)?.toInt() ?? 0,
      remainingCount: (json['remainingCount'] as num?)?.toInt() ?? 0,
      players: rawPlayers
          .whereType<Map>()
          .map((e) => PoolPlayerModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class AuctionSnapshotModel {
  const AuctionSnapshotModel({
    required this.roomId,
    required this.name,
    required this.tournamentId,
    required this.creatorId,
    required this.status,
    required this.inviteCode,
    required this.wallet,
    required this.squadSize,
    required this.maxMembers,
    required this.myMemberId,
    required this.userId,
    required this.members,
    this.currentLot,
  });

  final int roomId;
  final String name;
  final int tournamentId;
  final int creatorId;
  final String status;
  final String inviteCode;
  final int wallet;
  final int squadSize;
  final int maxMembers;
  final int myMemberId;
  final int userId;
  final List<RoomMemberModel> members;
  final LotViewModel? currentLot;

  bool get isCreator => creatorId == userId;

  AuctionSnapshotModel copyWith({
    String? status,
    List<RoomMemberModel>? members,
    LotViewModel? currentLot,
  }) {
    return AuctionSnapshotModel(
      roomId: roomId,
      name: name,
      tournamentId: tournamentId,
      creatorId: creatorId,
      status: status ?? this.status,
      inviteCode: inviteCode,
      wallet: wallet,
      squadSize: squadSize,
      maxMembers: maxMembers,
      myMemberId: myMemberId,
      userId: userId,
      members: members ?? this.members,
      currentLot: currentLot ?? this.currentLot,
    );
  }

  factory AuctionSnapshotModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    final rawLot = json['currentLot'];
    return AuctionSnapshotModel(
      roomId: (json['roomId'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      tournamentId: (json['tournamentId'] as num?)?.toInt() ?? 0,
      creatorId: (json['creatorId'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'LOBBY',
      inviteCode: json['inviteCode']?.toString() ?? '',
      wallet: (json['wallet'] as num?)?.toInt() ?? 0,
      squadSize: (json['squadSize'] as num?)?.toInt() ?? 0,
      maxMembers: (json['maxMembers'] as num?)?.toInt() ?? 0,
      myMemberId: (json['myMemberId'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      members: rawMembers
          .whereType<Map>()
          .map((e) => RoomMemberModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      currentLot: rawLot is Map
          ? LotViewModel.fromJson(Map<String, dynamic>.from(rawLot))
          : null,
    );
  }
}
