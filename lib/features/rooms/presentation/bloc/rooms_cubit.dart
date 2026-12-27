import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/storage/app_cache.dart';
import '../../data/models/room_models.dart';
import '../../domain/repositories/room_repository.dart';

class RoomsState {
  const RoomsState({
    this.rooms = const [],
    this.loading = false,
    this.hasFetchedOnce = false,
    this.error,
  });

  final List<RoomSummaryModel> rooms;
  final bool loading;
  final bool hasFetchedOnce;
  final String? error;

  int get activeCount => rooms
      .where((r) =>
          r.status == 'LIVE' || r.status == 'LOBBY' || r.status == 'PAUSED')
      .length;

  RoomsState copyWith({
    List<RoomSummaryModel>? rooms,
    bool? loading,
    bool? hasFetchedOnce,
    String? error,
    bool clearError = false,
  }) {
    return RoomsState(
      rooms: rooms ?? this.rooms,
      loading: loading ?? this.loading,
      hasFetchedOnce: hasFetchedOnce ?? this.hasFetchedOnce,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages the cached list of rooms.
///
/// Fetches once on app startup and only again on explicit user refresh
/// (or when cleared on logout).
class RoomsCubit extends Cubit<RoomsState> {
  RoomsCubit({
    required RoomRepository repository,
    required AppCache cache,
  })  : _repo = repository,
        _cache = cache,
        super(RoomsState(rooms: cache.readRooms()));

  final RoomRepository _repo;
  final AppCache _cache;

  /// Called once during app startup (and after login).
  Future<void> fetchAndCache() async {
    if (state.rooms.isEmpty) {
      emit(state.copyWith(loading: true, clearError: true));
    }
    try {
      final rooms = await _repo.listMyRooms();
      await _cache.writeRooms(rooms);
      emit(RoomsState(
        rooms: rooms,
        loading: false,
        hasFetchedOnce: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        loading: false,
        hasFetchedOnce: true,
        error: state.rooms.isEmpty ? e.toString() : null,
      ));
    }
  }

  /// Manual pull-to-refresh triggered by the user.
  Future<void> refresh() async {
    emit(state.copyWith(loading: state.rooms.isEmpty, clearError: true));
    try {
      final rooms = await _repo.listMyRooms();
      await _cache.writeRooms(rooms);
      emit(RoomsState(
        rooms: rooms,
        loading: false,
        hasFetchedOnce: true,
      ));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<RoomDetailModel> createRoom({
    required int tournamentId,
    required String name,
    required int maxMembers,
    required int wallet,
    required int squadSize,
    String? teamName,
  }) async {
    final created = await _repo.createRoom(
      tournamentId: tournamentId,
      name: name,
      maxMembers: maxMembers,
      wallet: wallet,
      squadSize: squadSize,
      teamName: teamName,
    );
    await refresh();
    return created;
  }

  Future<RoomDetailModel> joinRoom({
    required String inviteCode,
    required String teamName,
  }) async {
    final joined = await _repo.joinRoom(
      inviteCode: inviteCode,
      teamName: teamName,
    );
    await refresh();
    return joined;
  }

  void clear() {
    emit(const RoomsState());
  }
}
