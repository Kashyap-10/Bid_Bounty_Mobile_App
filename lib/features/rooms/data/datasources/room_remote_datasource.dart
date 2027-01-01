import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/room_models.dart';

class RoomRemoteDataSource {
  RoomRemoteDataSource(this._client);

  final DioClient _client;

  Future<List<RoomSummaryModel>> listMyRooms() async {
    final res = await _client.get<List<dynamic>>(ApiEndpoints.rooms);
    final raw = res.data ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => RoomSummaryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<RoomDetailModel> createRoom({
    required int tournamentId,
    required String name,
    required int maxMembers,
    required int wallet,
    required int squadSize,
    String? teamName,
  }) async {
    final res = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.rooms,
      data: {
        'tournamentId': tournamentId,
        'name': name,
        'maxMembers': maxMembers,
        'wallet': wallet,
        'squadSize': squadSize,
        if (teamName != null && teamName.isNotEmpty) 'teamName': teamName,
      },
    );
    return RoomDetailModel.fromJson(res.data ?? const {});
  }

  Future<RoomDetailModel> joinRoom({
    required String inviteCode,
    required String teamName,
  }) async {
    final res = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.joinRoom,
      data: {
        'inviteCode': inviteCode,
        'teamName': teamName,
      },
    );
    return RoomDetailModel.fromJson(res.data ?? const {});
  }

  Future<RoomDetailModel> getRoomDetail(int roomId) async {
    final res = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.roomDetail(roomId),
    );
    return RoomDetailModel.fromJson(res.data ?? const {});
  }

  Future<RoomDetailModel> archiveRoom(int roomId) async {
    final res = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.archiveRoom(roomId),
    );
    return RoomDetailModel.fromJson(res.data ?? const {});
  }

  Future<void> removeMember({
    required int roomId,
    required int memberId,
  }) async {
    await _client.delete<void>(
      ApiEndpoints.removeRoomMember(roomId, memberId),
    );
  }

  Future<void> deleteRoom(int roomId) async {
    await _client.delete<void>(ApiEndpoints.roomDetail(roomId));
  }

  Future<RoomPoolModel> getPool(
    int roomId, {
    int? round,
    String? categoryCode,
  }) async {
    final query = <String, dynamic>{
      if (round != null) 'round': round,
      if (categoryCode != null && categoryCode.isNotEmpty)
        'categoryCode': categoryCode,
    };
    final res = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.roomPool(roomId),
      queryParameters: query.isEmpty ? null : query,
    );
    return RoomPoolModel.fromJson(res.data ?? const {});
  }

  Future<List<SquadViewModel>> getSquads(int roomId) async {
    final res = await _client.get<List<dynamic>>(
      ApiEndpoints.roomSquads(roomId),
    );
    final raw = res.data ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => SquadViewModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<StandingViewModel>> getStandings(int roomId) async {
    final res = await _client.get<List<dynamic>>(
      ApiEndpoints.roomStandings(roomId),
    );
    final raw = res.data ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => StandingViewModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
