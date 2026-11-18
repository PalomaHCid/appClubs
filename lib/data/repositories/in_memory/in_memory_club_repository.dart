import '../../mock/mock_data.dart';
import '../../models/club_model.dart';
import '../club_repository.dart';

/// Clubes de ejemplo en memoria, solo para desarrollo del frontend.
class InMemoryClubRepository implements ClubRepository {
  @override
  Stream<List<ClubModel>> watchClubs() async* {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    yield List.unmodifiable(MockData.clubs);
  }
}
