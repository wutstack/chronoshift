import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// เก็บวันที่แบบ "วันในปฏิทิน" ไม่ใช่ช่วงเวลา
///
/// ถ้าเก็บเป็น unix timestamp ของเที่ยงคืนตามเครื่อง แล้วผู้ใช้เดินทางข้าม
/// โซนเวลา วันเดิมจะกลายเป็นคนละวันทันที จึงเก็บเป็นข้อความ `YYYY-MM-DD`
/// แบบเดียวกับชนิด `date` ของ Postgres ที่ฝั่ง Supabase ใช้
class DateOnlyConverter extends TypeConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  DateTime fromSql(String fromDb) => DateTime.parse(fromDb);

  @override
  String toSql(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

/// โปรเจกต์ — แกนร่วมที่งานและนัดหมายสังกัด
///
/// ตั้งชื่อคลาสของแถวว่า `ProjectRow` เพราะชื่อ `Project` เป็นของ entity
/// ในชั้น domain ซึ่งเป็นคนละอย่างกันโดยตั้งใจ
@DataClassName('ProjectRow')
@TableIndex(name: 'projects_created_idx', columns: {#createdAt})
class Projects extends Table {
  /// uuid v4 ที่สร้างฝั่ง client เพื่อให้ sync ขึ้น Supabase ทีหลังได้
  /// โดยไม่ชนกัน
  TextColumn get id => text()();

  TextColumn get name => text().withLength(min: 1, max: 120)();

  /// id ของสีจากจานสี หรือสีที่ผู้ใช้เลือกเองในรูปแบบ `#RRGGBB`
  TextColumn get color => text()();

  TextColumn get startDate =>
      text().map(const DateOnlyConverter()).nullable()();

  TextColumn get endDate => text().map(const DateOnlyConverter()).nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// งาน — สังกัดโปรเจกต์หนึ่งใบ หรือไม่สังกัดเลยก็ได้
///
/// "กล่องเข้า" ไม่ใช่แถวโปรเจกต์ปลอม แต่คือ [Tasks.projectId] ที่เป็น null
/// ลบโปรเจกต์แล้วงานจึงตกกลับกล่องเข้าเองด้วย `ON DELETE SET NULL`
/// ไม่ใช่หายไปพร้อมโปรเจกต์
@DataClassName('TaskRow')
class Tasks extends Table {
  TextColumn get id => text()();

  /// null = อยู่ในกล่องเข้า
  TextColumn get projectId => text().nullable().references(
    Projects,
    #id,
    onDelete: KeyAction.setNull,
  )();

  TextColumn get title => text().withLength(min: 1, max: 200)();

  /// มีคอลัมน์นี้ตั้งแต่ ticket 04 ทั้งที่ปุ่มติ๊กมาใน ticket 05
  /// เพื่อไม่ต้อง migrate ตารางซ้ำ
  BoolColumn get done => boolean().withDefault(const Constant(false))();

  TextColumn get startDate =>
      text().map(const DateOnlyConverter()).nullable()();

  TextColumn get endDate => text().map(const DateOnlyConverter()).nullable()();

  TextColumn get detail => text().withDefault(const Constant(''))();

  TextColumn get note => text().withDefault(const Constant(''))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Projects, Tasks])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'chronoshift'));

  /// เก็บ DateTime เป็นข้อความ ISO-8601 ไม่ใช่ unix timestamp
  ///
  /// แบบ unix เก็บได้แค่ระดับวินาที และคืนค่ากลับมาเป็นเวลาท้องถิ่นเสมอ
  /// ทำให้ `createdAt`/`updatedAt` เสียความเป็น UTC ที่ ADR-0001 กำหนดไว้
  /// ส่วนแบบข้อความตรงกับชนิด `timestamptz` ของ Postgres ที่จะ sync ไปหา
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);

  /// เพิ่มขึ้นทีละหนึ่งเมื่อมีตารางใหม่ (งาน นัดหมาย บริการ)
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // ตารางถูก "เพิ่ม" ทีละใบข้าม ticket จึงสร้างเฉพาะที่ยังไม่มี
      // ห้ามใช้ destructiveFallback เด็ดขาด เพราะจะล้างข้อมูลที่ใช้อยู่จริง
      //
      // ข้อจำกัดที่ต้องรู้ก่อนแก้ตาราง: loop นี้ออก CREATE TABLE IF NOT EXISTS
      // จึงรองรับแค่ "ตารางใบใหม่ทั้งใบ" เท่านั้น
      // - เพิ่มคอลัมน์ในตารางที่มีอยู่แล้ว → ต้องเรียก m.addColumn() แยกตาม
      //   ค่า from เอง ไม่งั้นเครื่องที่อัปเกรดมาจะเปิดแอปผ่านแล้วพังตอน query
      //   แรกด้วย "no such column" โดยไม่มีอะไรเตือนตอน migrate
      // - เพิ่ม @TableIndex → loop นี้วนแค่ allTables ไม่แตะ index ต้องสร้างเอง
      for (final table in allTables) {
        await m.createTable(table);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
