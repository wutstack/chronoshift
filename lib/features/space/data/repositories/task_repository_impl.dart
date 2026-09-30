import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/database/owner_scope.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// อ่าน/เขียนงานผ่าน drift และแปลงแถวเป็น entity ของโดเมน
class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(
    this._db, {
    required this._activeOwner,
    this.syncWrites,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final ActiveOwner _activeOwner;
  final SyncWriteNotifier? syncWrites;
  final Uuid _uuid;

  @override
  Stream<List<Task>> watchAll() => _activeOwner.bind((userId) {
    final query =
        _db.select(_db.tasks).join([
            leftOuterJoin(
              _db.projects,
              _db.projects.id.equalsExp(_db.tasks.projectId) &
                  ownedBy(_db.projects.userId, userId) &
                  _db.projects.deletedAt.isNull(),
            ),
          ])
          ..where(
            ownedBy(_db.tasks.userId, userId) & _db.tasks.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.asc(_db.tasks.createdAt)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (result) => _toEntity(
              result.readTable(_db.tasks),
              visibleProjectId: result.readTableOrNull(_db.projects)?.id,
            ),
          )
          .toList(),
    );
  });

  @override
  Future<Task> create({
    required String title,
    String? projectId,
    DateTime? startDate,
    DateTime? endDate,
    String detail = '',
    String note = '',
  }) async {
    final userId = _activeOwner.userId;
    await ensureProjectOwned(_db, projectId: projectId, userId: userId);
    final now = DateTime.now().toUtc();
    final task = Task(
      id: _uuid.v4(),
      title: title,
      done: false,
      projectId: projectId,
      startDate: startDate,
      endDate: endDate,
      detail: detail,
      note: note,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.tasks).insert(_toRow(task, userId: userId));
    syncWrites?.notify(userId);
    return task;
  }

  @override
  Future<void> update(Task task) async {
    final userId = _activeOwner.userId;
    await ensureProjectOwned(_db, projectId: task.projectId, userId: userId);
    final changed =
        await (_db.update(_db.tasks)..where(
              (t) =>
                  t.id.equals(task.id) &
                  ownedBy(t.userId, userId) &
                  t.deletedAt.isNull(),
            ))
            .write(
              _toRow(
                task.copyWith(updatedAt: DateTime.now().toUtc()),
                userId: userId,
              ).toCompanion(false),
            );
    if (changed == 0) {
      throw StateError('Task does not belong to the active owner.');
    }
    syncWrites?.notify(userId);
  }

  @override
  Future<void> delete(String id) async {
    final userId = _activeOwner.userId;
    final now = DateTime.now().toUtc();
    final changed =
        await (_db.update(_db.tasks)..where(
              (t) =>
                  t.id.equals(id) &
                  ownedBy(t.userId, userId) &
                  t.deletedAt.isNull(),
            ))
            .write(
              TasksCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
                syncPending: const Value(true),
              ),
            );
    if (changed > 0) syncWrites?.notify(userId);
  }

  Task _toEntity(TaskRow row, {String? visibleProjectId}) => Task(
    id: row.id,
    title: row.title,
    done: row.done,
    projectId: visibleProjectId,
    startDate: row.startDate,
    endDate: row.endDate,
    detail: row.detail,
    note: row.note,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  TaskRow _toRow(Task task, {required String? userId}) => TaskRow(
    id: task.id,
    userId: userId,
    title: task.title,
    done: task.done,
    projectId: task.projectId,
    startDate: task.startDate,
    endDate: task.endDate,
    detail: task.detail,
    note: task.note,
    createdAt: task.createdAt,
    updatedAt: task.updatedAt,
    syncPending: true,
  );
}
