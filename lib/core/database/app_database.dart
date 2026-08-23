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

@DriftDatabase(tables: [Projects])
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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // ตารางถูก "เพิ่ม" ทีละใบข้าม ticket จึงสร้างเฉพาะที่ยังไม่มี
      // ห้ามใช้ destructiveFallback เด็ดขาด เพราะจะล้างข้อมูลที่ใช้อยู่จริง
      for (final table in allTables) {
        await m.createTable(table);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
