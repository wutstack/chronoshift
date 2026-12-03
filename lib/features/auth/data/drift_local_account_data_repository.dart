import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/features/auth/domain/repositories/local_account_data_repository.dart';

class DriftLocalAccountDataRepository implements LocalAccountDataRepository {
  DriftLocalAccountDataRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> deleteAllOf(String userId) {
    return _db.transaction(() async {
      // Task/Event ก่อน Project เพราะ FK ของลูกตั้งเป็น set null
      // ลบลูกก่อนจึงไม่มีแถวที่กำลังจะหายถูกแก้ไขระหว่างทาง
      await (_db.delete(
        _db.tasks,
      )..where((row) => row.userId.equals(userId))).go();
      await (_db.delete(
        _db.events,
      )..where((row) => row.userId.equals(userId))).go();
      await (_db.delete(
        _db.subscriptions,
      )..where((row) => row.userId.equals(userId))).go();
      await (_db.delete(
        _db.projects,
      )..where((row) => row.userId.equals(userId))).go();
      await (_db.delete(
        _db.syncPullCursors,
      )..where((row) => row.userId.equals(userId))).go();
    });
  }
}
