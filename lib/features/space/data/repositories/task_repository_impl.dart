import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// อ่าน/เขียนงานผ่าน drift และแปลงแถวเป็น entity ของโดเมน
class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<Task>> watchAll() {
    final query = _db.select(_db.tasks)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(_toEntity).toList());
  }

  @override
  Future<Task> create({
    required String title,
    String? projectId,
    DateTime? startDate,
    DateTime? endDate,
    String detail = '',
    String note = '',
  }) async {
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

    await _db.into(_db.tasks).insert(_toRow(task));
    return task;
  }

  @override
  Future<void> update(Task task) async {
    await _db
        .update(_db.tasks)
        .replace(_toRow(task.copyWith(updatedAt: DateTime.now().toUtc())));
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.tasks)..where((t) => t.id.equals(id))).go();
  }

  Task _toEntity(TaskRow row) => Task(
    id: row.id,
    title: row.title,
    done: row.done,
    projectId: row.projectId,
    startDate: row.startDate,
    endDate: row.endDate,
    detail: row.detail,
    note: row.note,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  TaskRow _toRow(Task task) => TaskRow(
    id: task.id,
    title: task.title,
    done: task.done,
    projectId: task.projectId,
    startDate: task.startDate,
    endDate: task.endDate,
    detail: task.detail,
    note: task.note,
    createdAt: task.createdAt,
    updatedAt: task.updatedAt,
  );
}
