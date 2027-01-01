import '../../domain/repositories/room_repository.dart';
import '../datasources/room_remote_datasource.dart';
import '../models/room_models.dart';

class RoomRepositoryImpl implements RoomRepository {
  RoomRepositoryImpl(this._remote);

  final RoomRemoteDataSource _remote;

  @override
  Future<List<RoomSummaryModel>> listMyRooms() => _remote.listMyRooms();

  @override
  Future<RoomDetailModel> createRoom({
    required int tournamentId,
    required String name,
    required int maxMembers,
    required int wallet,
    required int squadSize,
    String? teamName,
  }) {
    return _remote.createRoom(
      tournamentId: tournamentId,
      name: name.trim(),
      maxMembers: maxMembers,
      wallet: wallet,
      squadSize: squadSize,
      teamName: teamName?.trim(),
    );
  }

  @override
  Future<RoomDetailModel> joinRoom({
    required String inviteCode,
    required String teamName,
  }) {
    return _remote.joinRoom(
      inviteCode: inviteCode.trim().toUpperCase(),
      teamName: teamName.trim(),
    );
  }

  @override
  Future<RoomDetailModel> getRoomDetail(int roomId) =>
      _remote.getRoomDetail(roomId);

  @override
  Future<RoomDetailModel> archiveRoom(int roomId) =>
      _remote.archiveRoom(roomId);

  @override
  Future<void> removeMember({required int roomId, required int memberId}) =>
      _remote.removeMember(roomId: roomId, memberId: memberId);

  @override
  Future<void> deleteRoom(int roomId) => _remote.deleteRoom(roomId);

  @override
  Future<RoomPoolModel> getPool(
    int roomId, {
    int? round,
    String? categoryCode,
  }) =>
      _remote.getPool(roomId, round: round, categoryCode: categoryCode);

  @override
  Future<List<SquadViewModel>> getSquads(int roomId) =>
      _remote.getSquads(roomId);

  @override
  Future<List<StandingViewModel>> getStandings(int roomId) =>
      _remote.getStandings(roomId);
}
