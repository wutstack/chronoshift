import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// อ่าน/เขียนโปรเจกต์ผ่าน drift และแปลงแถวเป็น entity ของโดเมน
///
/// id กับเวลาถูกตั้งที่ชั้นนี้ (ไม่ใช่ใน use case) เพราะเป็นเรื่องของที่เก็บ
/// ข้อมูล ทำให้ชั้น domain ไม่ต้องรู้จักนาฬิกาหรือตัวสร้าง uuid
class ProjectRepositoryImpl implements ProjectRepository {
  ProjectRepositoryImpl(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<Project>> watchAll() {
    final query = _db.select(_db.projects)
      ..orderBy([(p) => OrderingTerm.asc(p.createdAt)]);
    return query.watch().map((rows) => rows.map(_toEntity).toList());
  }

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

    await _db.into(_db.projects).insert(_toRow(project));
    return project;
  }

  @override
  Future<void> update(Project project) async {
    await _db
        .update(_db.projects)
        .replace(
          _toRow(project.copyWith(updatedAt: DateTime.now().toUtc())),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.projects)..where((p) => p.id.equals(id))).go();
  }

  Project _toEntity(ProjectRow row) => Project(
    id: row.id,
    name: row.name,
    color: row.color,
    startDate: row.startDate,
    endDate: row.endDate,
    // เวลาที่ออกจากฐานข้อมูลอาจมาในรูปเวลาท้องถิ่น บังคับเป็น UTC เสมอ
    // เพื่อให้ทั้งแอปเทียบเวลากันได้โดยไม่ต้องเดาว่าใครเป็นโซนไหน
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  ProjectRow _toRow(Project project) => ProjectRow(
    id: project.id,
    name: project.name,
    color: project.color,
    startDate: project.startDate,
    endDate: project.endDate,
    createdAt: project.createdAt,
    updatedAt: project.updatedAt,
  );
}
