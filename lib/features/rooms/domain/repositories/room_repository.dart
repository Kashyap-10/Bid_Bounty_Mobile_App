import '../../data/models/room_models.dart';

abstract class RoomRepository {
  Future<List<RoomSummaryModel>> listMyRooms();
  Future<RoomDetailModel> createRoom({
    required int tournamentId,
    required String name,
    required int maxMembers,
    required int wallet,
    required int squadSize,
    String? teamName,
  });
  Future<RoomDetailModel> joinRoom({
    required String inviteCode,
    required String teamName,
  });
  Future<RoomDetailModel> getRoomDetail(int roomId);
  Future<RoomDetailModel> archiveRoom(int roomId);
  Future<void> removeMember({required int roomId, required int memberId});
  Future<void> deleteRoom(int roomId);
  Future<RoomPoolModel> getPool(
    int roomId, {
    int? round,
    String? categoryCode,
  });
  Future<List<SquadViewModel>> getSquads(int roomId);
  Future<List<StandingViewModel>> getStandings(int roomId);
}
