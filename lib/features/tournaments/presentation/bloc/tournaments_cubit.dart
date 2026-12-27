import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/storage/app_cache.dart';
import '../../data/models/tournament_models.dart';
import '../../domain/repositories/tournament_repository.dart';

class TournamentsState {
  const TournamentsState({
    this.tournaments = const [],
    this.loading = false,
    this.hasFetchedOnce = false,
    this.error,
  });

  final List<TournamentModel> tournaments;
  final bool loading;
  final bool hasFetchedOnce;
  final String? error;

  TournamentsState copyWith({
    List<TournamentModel>? tournaments,
    bool? loading,
    bool? hasFetchedOnce,
    String? error,
    bool clearError = false,
  }) {
    return TournamentsState(
      tournaments: tournaments ?? this.tournaments,
      loading: loading ?? this.loading,
      hasFetchedOnce: hasFetchedOnce ?? this.hasFetchedOnce,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages cached active tournaments.
class TournamentsCubit extends Cubit<TournamentsState> {
  TournamentsCubit({
    required TournamentRepository repository,
    required AppCache cache,
  })  : _repo = repository,
        _cache = cache,
        super(TournamentsState(tournaments: cache.readTournaments()));

  final TournamentRepository _repo;
  final AppCache _cache;

  /// Fetches only if not yet fetched this session (keeps cache warm).
  Future<void> loadIfNeeded() async {
    if (state.hasFetchedOnce && state.tournaments.isNotEmpty) return;
    await refresh();
  }

  /// Manual or startup refresh from the API, updating the persistent cache.
  Future<void> refresh() async {
    if (state.tournaments.isEmpty) {
      emit(state.copyWith(loading: true, clearError: true));
    }
    try {
      final list = await _repo.listActiveTournaments();
      await _cache.writeTournaments(list);
      emit(TournamentsState(
        tournaments: list,
        loading: false,
        hasFetchedOnce: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        loading: false,
        hasFetchedOnce: true,
        error: state.tournaments.isEmpty ? e.toString() : null,
      ));
    }
  }

  void clear() {
    emit(const TournamentsState());
  }
}
