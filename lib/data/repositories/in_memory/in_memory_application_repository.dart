import 'dart:async';

import '../../models/application_model.dart';
import '../application_repository.dart';

/// Postulaciones guardadas en memoria, solo para desarrollo del frontend.
class InMemoryApplicationRepository implements ApplicationRepository {
  final List<ApplicationModel> _applications = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();

  List<ApplicationModel> _forStudent(String studentUid) {
    final result = _applications
        .where((application) => application.studentUid == studentUid)
        .toList();

    result.sort((a, b) {
      final timeA = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final timeB = b.createdAt?.millisecondsSinceEpoch ?? 0;
      return timeB.compareTo(timeA);
    });

    return result;
  }

  @override
  Stream<List<ApplicationModel>> watchStudentApplications(
    String studentUid,
  ) async* {
    yield _forStudent(studentUid);
    yield* _changes.stream.map((_) => _forStudent(studentUid));
  }

  @override
  Future<void> submitApplication({
    required String studentUid,
    required String clubId,
    required String fullName,
    required String boleta,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));

    _applications.add(
      ApplicationModel(
        id: 'application-${DateTime.now().microsecondsSinceEpoch}',
        studentUid: studentUid,
        clubId: clubId,
        fullName: fullName,
        boleta: boleta,
        createdAt: DateTime.now(),
      ),
    );

    _changes.add(null);
  }
}
