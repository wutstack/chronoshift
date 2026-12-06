import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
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

/// เก็บเวลาของนัดเป็นข้อความ `HH:mm` ตามชนิด `time` ของ Postgres
///
/// เก็บเป็นจำนวนนาทีก็ทำได้และเทียบง่ายกว่า แต่จะ sync ขึ้น Supabase ไม่ได้
/// โดยไม่แปลงทั้งคอลัมน์ และไปนั่งอ่านฐานข้อมูลตรง ๆ ตอนดีบักไม่รู้เรื่อง
class DayTimeConverter extends TypeConverter<Duration, String> {
  const DayTimeConverter();

  @override
  Duration fromSql(String fromDb) => parseDayTime(fromDb);

  @override
  String toSql(Duration value) => formatDayTime(value);
}

/// โปรเจกต์ — แกนร่วมที่งานและนัดหมายสังกัด
///
/// ตั้งชื่อคลาสของแถวว่า `ProjectRow` เพราะชื่อ `Project` เป็นของ entity
/// ในชั้น domain ซึ่งเป็นคนละอย่างกันโดยตั้งใจ
@DataClassName('ProjectRow')
@TableIndex(name: 'projects_created_idx', columns: {#createdAt})
@TableIndex(name: 'projects_user_created_idx', columns: {#userId, #createdAt})
class Projects extends Table {
  /// uuid v4 ที่สร้างฝั่ง client เพื่อให้ sync ขึ้น Supabase ทีหลังได้
  /// โดยไม่ชนกัน
  TextColumn get id => text()();

  /// `null` = Guest, UUID = User จาก Supabase Auth namespace
  TextColumn get userId => text().nullable()();

  TextColumn get name => text().withLength(min: 1, max: 120)();

  /// id ของสีจากจานสี หรือสีที่ผู้ใช้เลือกเองในรูปแบบ `#RRGGBB`
  TextColumn get color => text()();

  TextColumn get startDate =>
      text().map(const DateOnlyConverter()).nullable()();

  TextColumn get endDate => text().map(const DateOnlyConverter()).nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get syncPending => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// งาน — สังกัดโปรเจกต์หนึ่งใบ หรือไม่สังกัดเลยก็ได้
///
/// "กล่องเข้า" ไม่ใช่แถวโปรเจกต์ปลอม แต่คือ [Tasks.projectId] ที่เป็น null
/// ลบโปรเจกต์แล้วงานจึงตกกลับกล่องเข้าเองด้วย `ON DELETE SET NULL`
/// ไม่ใช่หายไปพร้อมโปรเจกต์
@DataClassName('TaskRow')
@TableIndex(name: 'tasks_user_created_idx', columns: {#userId, #createdAt})
class Tasks extends Table {
  TextColumn get id => text()();

  /// `null` = Guest, UUID = User จาก Supabase Auth namespace
  TextColumn get userId => text().nullable()();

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

  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get syncPending => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// นัดหมาย — อยู่ในวันเดียว มีเวลาเริ่ม–จบ
///
/// เก็บ `project_id` เป็น `ON DELETE SET NULL` เหมือนงาน ลบโปรเจกต์แล้วนัดต้อง
/// ยังอยู่ (แค่ไม่สังกัดใคร) เพราะนัดที่ผู้ใช้จดไว้คือของจริงในปฏิทินของเขา
/// ไม่ใช่ของที่แถมมากับโปรเจกต์
@DataClassName('EventRow')
@TableIndex(
  name: 'events_date_start_created_idx',
  columns: {#eventDate, #startTime, #createdAt},
)
@TableIndex(
  name: 'events_user_date_start_created_idx',
  columns: {#userId, #eventDate, #startTime, #createdAt},
)
class Events extends Table {
  TextColumn get id => text()();

  /// `null` = Guest, UUID = User จาก Supabase Auth namespace
  TextColumn get userId => text().nullable()();

  /// null = ไม่สังกัดโปรเจกต์ แสดงเป็น "กล่องเข้า"
  TextColumn get projectId => text().nullable().references(
    Projects,
    #id,
    onDelete: KeyAction.setNull,
  )();

  TextColumn get title => text().withLength(min: 1, max: 200)();

  TextColumn get eventDate => text().map(const DateOnlyConverter())();

  TextColumn get startTime => text().map(const DayTimeConverter())();

  /// บังคับมีค่าใน v1 ต่างจาก schema ฝั่ง Supabase ที่ให้ null ได้ —
  /// การตรวจนัดชนใน ticket 09 ต้องใช้เวลาจบ
  TextColumn get endTime => text().map(const DayTimeConverter())();

  /// เก็บชื่อค่าของ [EventKind] ตรง ๆ ให้ตรงกับ CHECK ของ Supabase
  ///
  /// ตารางในไฟล์นี้อ้าง enum ของฟีเจอร์ได้ เพราะค่าที่คอลัมน์ยอมรับคือส่วนหนึ่ง
  /// ของ schema อยู่แล้ว — แยกออกไปก็ได้แค่ switch แปลงสตริงซ้ำสองที่
  TextColumn get kind => textEnum<EventKind>()();

  TextColumn get meetingLink => text().withDefault(const Constant(''))();

  IntColumn get travelMinutes => integer().withDefault(const Constant(30))();

  /// เตือนก่อนเริ่มกี่นาที (1–1440) `null` = ไม่เตือน (v9)
  ///
  /// ค่าตั้งต้น 15 เท่ากับฝั่ง Supabase นัดเดิมจึงเตือนเท่ากันทุกเครื่อง
  /// ช่วงค่าตรวจที่ชั้น domain (`assertValidReminderMinutes`) ไม่ใส่ CHECK
  /// ที่นี่เหมือน `travel_minutes`
  IntColumn get reminderMinutes =>
      integer().nullable().withDefault(const Constant(15))();

  /// ปลุกแบบนาฬิกาแทนแจ้งเตือนธรรมดา (v9)
  BoolColumn get alarm => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get syncPending => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  /// ด่านสุดท้ายของกติกา "เวลาจบ ≥ เวลาเริ่ม" ที่ชั้น domain บังคับอยู่แล้ว
  ///
  /// เทียบข้อความได้ตรงเพราะ `HH:mm` เติมศูนย์หน้าเสมอ ลำดับตัวอักษรจึงเท่ากับ
  /// ลำดับเวลา (`09:00` < `10:00`) เก็บไว้เพื่อให้ bug ที่เล็ดลอด domain ไป
  /// ดังตอนเขียน ไม่ใช่ไปโผล่เป็นนัดเพี้ยนบนจอ
  @override
  List<String> get customConstraints => const [
    'CHECK (end_time >= start_time)',
  ];
}

/// บริการที่สมัครไว้ — ไม่มี `project_id` เพราะไม่ผูกกับโปรเจกต์ใด (CONTEXT.md)
@DataClassName('SubscriptionRow')
@TableIndex(
  name: 'subscriptions_user_created_idx',
  columns: {#userId, #createdAt},
)
class Subscriptions extends Table {
  TextColumn get id => text()();

  /// `null` = Guest, UUID = User จาก Supabase Auth namespace
  TextColumn get userId => text().nullable()();

  TextColumn get name => text().withLength(min: 1, max: 200)();

  /// เก็บชื่อค่าของ [SubCategory] ตรง ๆ เหมือน [Events.kind]
  TextColumn get category => textEnum<SubCategory>()();

  /// เก็บชื่อค่าของ [BillingCycle] ตรง ๆ — รวม `daily` ที่
  /// `supabase/migrations/` เดิมไม่มี ตาม ticket 10
  TextColumn get billingCycle => textEnum<BillingCycle>()();

  RealColumn get price => real()();

  /// เก็บ THB เสมอใน v1 — คอลัมน์นี้มีไว้ให้ตรงกับ schema เผื่อรองรับหลาย
  /// สกุลเงินใน phase 2 แต่ฟอร์มไม่มีตัวเลือกให้เปลี่ยน (ticket 10)
  TextColumn get currency => text().withDefault(const Constant('THB'))();

  TextColumn get nextBillingDate => text().map(const DateOnlyConverter())();

  TextColumn get payment => text().withDefault(const Constant(''))();

  TextColumn get account => text().withDefault(const Constant(''))();

  BoolColumn get autoRenew => boolean().withDefault(const Constant(true))();

  TextColumn get note => text().withDefault(const Constant(''))();

  /// เก็บชื่อค่าของ [SubscriptionStatus] ตรง ๆ
  TextColumn get status => textEnum<SubscriptionStatus>()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get syncPending => boolean().withDefault(const Constant(true))();

  /// key ของ Service icon หรือ `null` = ตัวอักษรตัวแรกของชื่อ (v8)
  ///
  /// ไม่มี CHECK ว่าต้องเป็น key ที่รู้จัก ทั้งที่นี่และฝั่ง Supabase เพราะ
  /// เครื่องที่แอปใหม่กว่าอาจซิงก์ key ที่รุ่นนี้ยังไม่มีมา ต้องเก็บไว้ได้
  TextColumn get icon => text().nullable()();

  /// เตือนก่อนวันตัดเงินกี่วัน (0–30) `null` = ไม่เตือน (v9)
  ///
  /// ค่าตั้งต้น 1 เท่ากับฝั่ง Supabase ช่วงค่าตรวจที่ชั้น domain
  /// (`assertValidReminderDays`)
  IntColumn get reminderDays =>
      integer().nullable().withDefault(const Constant(1))();

  /// วันตัดเงินล่าสุดที่รู้ว่าตัดไปแล้ว `null` = ไม่รู้ (v9)
  ///
  /// แถวเดิมเป็น `null` เพราะย้อนรู้ไม่ได้ว่ารอบไหนตัดจริง
  TextColumn get lastBilledDate =>
      text().map(const DateOnlyConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  /// ด่านสุดท้ายของกติกา "ราคาต้องไม่ติดลบ" ที่ชั้น domain บังคับอยู่แล้ว
  /// (เหมือน `CHECK (end_time >= start_time)` ของ [Events])
  @override
  List<String> get customConstraints => const ['CHECK (price >= 0)'];
}

@DataClassName('SyncPullCursorRow')
class SyncPullCursors extends Table {
  TextColumn get userId => text()();
  TextColumn get syncTable => text()();
  DateTimeColumn get cursor => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {userId, syncTable};
}

@DriftDatabase(
  tables: [Projects, Tasks, Events, Subscriptions, SyncPullCursors],
)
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

  /// เพิ่มขึ้นทีละหนึ่งเมื่อ schema เปลี่ยนและต้องมี upgrade path ชัดเจน
  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // v1-v4 เพิ่มตารางใหม่ทีละใบ:
      // v1 projects → v2 tasks → v3 events → v4 subscriptions.
      // v5 เพิ่ม composite index ของ Events สำหรับ watchByDate().
      // v6 เพิ่ม nullable user_id ให้ข้อมูลหลักทั้งหมด (null = Guest)
      // พร้อม owner-scoped indexes โดยไม่แตะข้อมูลเดิม.
      if (from < 2) {
        await m.createTable(tasks);
      }
      if (from < 3) {
        await m.createTable(events);
      }
      if (from < 4) {
        await m.createTable(subscriptions);
      }
      if (from < 5) {
        await m.createIndex(eventsDateStartCreatedIdx);
      }
      if (from < 6) {
        // ตารางที่ถูก create ระหว่าง migration จากเวอร์ชันเก่า จะใช้ shape
        // ปัจจุบันอยู่แล้ว จึง addColumn เฉพาะตารางที่มีอยู่ตั้งแต่ source
        // version เพื่อไม่สร้าง user_id ซ้ำตอน migrate v1-v3 มาถึง v6.
        await m.addColumn(projects, projects.userId);
        if (from >= 2) {
          await m.addColumn(tasks, tasks.userId);
        }
        if (from >= 3) {
          await m.addColumn(events, events.userId);
        }
        if (from >= 4) {
          await m.addColumn(subscriptions, subscriptions.userId);
        }
        await m.createIndex(projectsUserCreatedIdx);
        await m.createIndex(tasksUserCreatedIdx);
        await m.createIndex(eventsUserDateStartCreatedIdx);
        await m.createIndex(subscriptionsUserCreatedIdx);
      }
      if (from < 7) {
        await m.addColumn(projects, projects.deletedAt);
        await m.addColumn(projects, projects.syncPending);
        if (from >= 2) {
          await m.addColumn(tasks, tasks.deletedAt);
          await m.addColumn(tasks, tasks.syncPending);
        }
        if (from >= 3) {
          await m.addColumn(events, events.deletedAt);
          await m.addColumn(events, events.syncPending);
        }
        if (from >= 4) {
          await m.addColumn(subscriptions, subscriptions.deletedAt);
          await m.addColumn(subscriptions, subscriptions.syncPending);
        }
        await m.createTable(syncPullCursors);

        for (final tableName in [
          'projects',
          'tasks',
          'events',
          'subscriptions',
        ]) {
          await customStatement(
            'UPDATE $tableName '
            'SET sync_pending = CASE WHEN user_id IS NULL THEN 0 ELSE 1 END',
          );
        }
      }
      if (from < 8) {
        // v8 เพิ่ม Service icon ให้ subscriptions แถวเดิมได้ `null`
        // (ตัวอักษรตัวแรก) ไม่ตั้ง sync_pending ใหม่ เพราะค่าบน cloud ก็เป็น
        // null อยู่แล้ว ไม่มีอะไรต้องส่งขึ้นไป
        if (from >= 4) {
          await m.addColumn(subscriptions, subscriptions.icon);
        }
      }
      if (from < 9) {
        // v9 เพิ่มช่องเตือนของนัดและบริการ กับวันตัดเงินล่าสุดของบริการ
        // แถวเดิมได้ค่าตั้งต้นของคอลัมน์ (เตือน 15 นาที, ไม่ปลุก, เตือน 1 วัน,
        // ไม่รู้วันตัดเงินล่าสุด) เท่ากับ migration ฝั่ง Supabase จึงไม่ตั้ง
        // sync_pending ใหม่ — ไม่มีอะไรต่างจาก cloud ให้ส่งขึ้นไป
        //
        // เพิ่มเฉพาะตารางที่มีอยู่แล้วตอนเริ่ม (events เกิดที่ v3,
        // subscriptions ที่ v4) ตารางที่เพิ่งสร้างด้านบนมีคอลัมน์ครบแล้ว
        if (from >= 3) {
          await m.addColumn(events, events.reminderMinutes);
          await m.addColumn(events, events.alarm);
        }
        if (from >= 4) {
          await m.addColumn(subscriptions, subscriptions.reminderDays);
          await m.addColumn(subscriptions, subscriptions.lastBilledDate);
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
