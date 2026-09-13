import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/database/owner_scope.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// อ่าน/เขียนโปรเจกต์ผ่าน drift และแปลงแถวเป็น entity ของโดเมน
class ProjectRepositoryImpl implements ProjectRepository {
  ProjectRepositoryImpl(
    this._db, {
    required this._activeOwner,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final ActiveOwner _activeOwner;
  final Uuid _uuid;

  @override
  Stream<List<Project>> watchAll() => _activeOwner.bind((userId) {
    final query = _db.select(_db.projects)
      ..where((p) => ownedBy(p.userId, userId))
      ..orderBy([(p) => OrderingTerm.asc(p.createdAt)]);
    return query.watch().map((rows) => rows.map(_toEntity).toList());
  });

  @override
  Future<Project> create({
    required String name,
    required String color,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final now = DateTime.now().toUtc();
    final project = Project(
      id: _uuid.v4(),
      name: name,
      color: color,
      startDate: startDate,
      endDate: endDate,
      createdAt: now,
      updatedAt: now,
    );

    await _db
        .into(_db.projects)
        .insert(
          _toRow(project, userId: _activeOwner.userId),
        );
    return project;
  }

  @override
  Future<void> update(Project project) async {
    final userId = _activeOwner.userId;
    final changed =
        await (_db.update(_db.projects)..where(
              (p) => p.id.equals(project.id) & ownedBy(p.userId, userId),
            ))
            .write(
              _toRow(
                project.copyWith(updatedAt: DateTime.now().toUtc()),
                userId: userId,
              ).toCompanion(false),
            );
    if (changed == 0) {
      throw StateError('Project does not belong to the active owner.');
    }
  }

  @override
  Future<void> delete(String id) async {
    final userId = _activeOwner.userId;
    await (_db.delete(
      _db.projects,
    )..where((p) => p.id.equals(id) & ownedBy(p.userId, userId))).go();
  }

  Project _toEntity(ProjectRow row) => Project(
    id: row.id,
    name: row.name,
    color: row.color,
    startDate: row.startDate,
    endDate: row.endDate,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  ProjectRow _toRow(Project project, {required String? userId}) => ProjectRow(
    id: project.id,
    userId: userId,
    name: project.name,
    color: project.color,
    startDate: project.startDate,
    endDate: project.endDate,
    createdAt: project.createdAt,
    updatedAt: project.updatedAt,
  );
}
