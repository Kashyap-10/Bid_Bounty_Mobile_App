import '../../domain/repositories/tournament_repository.dart';
import '../datasources/tournament_remote_datasource.dart';
import '../models/tournament_models.dart';

class TournamentRepositoryImpl implements TournamentRepository {
  TournamentRepositoryImpl(this._remote);

  final TournamentRemoteDataSource _remote;

  @override
  Future<List<TournamentModel>> listActiveTournaments() {
    return _remote.listActiveTournaments();
  }
}
