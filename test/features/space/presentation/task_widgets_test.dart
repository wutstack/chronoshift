import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Project _project({String id = 'p1', String name = 'รีแบรนด์เว็บไซต์'}) {
  final now = DateTime.utc(2026, 8, 23);
  return Project(
    id: id,
    name: name,
    color: 'purple',
    createdAt: now,
    updatedAt: now,
  );
}

Task _task({
  String id = 't1',
  String title = 'ออกแบบหน้าแรก',
  String? projectId,
  String detail = '',
  String note = '',
}) {
  final now = DateTime.utc(2026, 8, 23);
  return Task(
    id: id,
    title: title,
    done: false,
    projectId: projectId,
    detail: detail,
    note: note,
    createdAt: now,
    updatedAt: now,
  );
}

Future<void> pumpInApp(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      home: Scaffold(body: child),
    ),
  );
}

/// เปิดแอปแล้วรอจน splash พาเข้า Space
Future<void> pumpToSpace(WidgetTester tester) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

/// กดปุ่ม + ที่แถบล่าง (คนละปุ่มกับ "+ โปรเจกต์" บนหัวจอ) แล้วบันทึกงานหนึ่งใบ
Future<void> addTask(WidgetTester tester, String title) async {
  await tester.tap(
    find.descendant(
      of: find.byType(LensNavBar),
      matching: find.byIcon(Icons.add_rounded),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, title);
  await tester.pump();
  await tester.tap(find.text('บันทึก'));
  await tester.pumpAndSettle();
}

Future<void> addProject(WidgetTester tester, String name) async {
  await tester.tap(find.text('โปรเจกต์'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, name);
  await tester.pump();
  await tester.tap(find.text('บันทึก'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('groupTasks', () {
    test('กล่องเข้าปักบนสุด และมาก่อนโปรเจกต์เสมอ', () {
      final groups = groupTasks(
        projects: [_project()],
        tasks: [
          _task(projectId: 'p1'),
          _task(id: 't2'),
        ],
        filterId: null,
      );

      expect(groups.map((g) => g.project?.id), [null, 'p1']);
    });

    test('ไม่มีงานในกล่องเข้า กลุ่มกล่องเข้าไม่โผล่', () {
      final groups = groupTasks(
        projects: [_project()],
        tasks: [_task(projectId: 'p1')],
        filterId: null,
      );

      expect(groups.single.project?.id, 'p1');
    });

    test('โปรเจกต์ที่ไม่มีงานถูกซ่อนในมุมมองทั้งหมด', () {
      final groups = groupTasks(
        projects: [
          _project(),
          _project(id: 'p2', name: 'สุขภาพ'),
        ],
        tasks: [_task(projectId: 'p2')],
        filterId: null,
      );

      expect(groups.map((g) => g.project?.id), ['p2']);
    });

    test('กรองโปรเจกต์ที่ไม่มีงาน ยังต้องเห็นกลุ่มเปล่าของมัน', () {
      final groups = groupTasks(
        projects: [_project()],
        tasks: const [],
        filterId: 'p1',
      );

      expect(groups.single.project?.id, 'p1');
      expect(groups.single.tasks, isEmpty);
    });

    test('กรองอยู่ กล่องเข้าไม่โผล่แม้จะมีงานค้าง', () {
      final groups = groupTasks(
        projects: [_project()],
        tasks: [
          _task(),
          _task(id: 't2', projectId: 'p1'),
        ],
        filterId: 'p1',
      );

      expect(groups.map((g) => g.project?.id), ['p1']);
    });

    test('ยังไม่มีงานเลยทั้งแอป ไม่มีกลุ่มไหนเหลือ', () {
      expect(
        groupTasks(projects: [_project()], tasks: const [], filterId: null),
        isEmpty,
      );
    });
  });

  group('TaskFormSheet', () {
    testWidgets('ชื่อยังว่าง กดบันทึกไม่ได้', (tester) async {
      var saved = 0;
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) => saved++),
      );

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved, 0);
    });

    testWidgets('งานใหม่ตั้งต้นที่กล่องเข้าและวันนี้ถึงวันนี้', (tester) async {
      TaskDraft? draft;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: [_project()],
          onSave: (value) => draft = value,
        ),
      );

      await tester.enterText(find.byType(TextField).first, '  จองตั๋ว  ');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.title, 'จองตั๋ว');
      expect(draft?.projectId, isNull);
      expect(draft?.startDate, today());
      expect(draft?.endDate, today());
    });

    testWidgets('เปิดจากโปรเจกต์ที่กรองอยู่ ฟอร์มเลือกโปรเจกต์นั้นให้เลย', (
      tester,
    ) async {
      TaskDraft? draft;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: [_project()],
          defaultProjectId: 'p1',
          onSave: (value) => draft = value,
        ),
      );

      await tester.enterText(find.byType(TextField).first, 'ออกแบบหน้าแรก');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.projectId, 'p1');
    });

    testWidgets('ย้ายงานกลับกล่องเข้าได้', (tester) async {
      TaskDraft? draft;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: [_project()],
          task: _task(projectId: 'p1'),
          onSave: (value) => draft = value,
        ),
      );

      await tester.tap(find.text('กล่องเข้า'));
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();

      expect(draft?.projectId, isNull);
    });

    testWidgets('ตอนแก้ไขมีปุ่มลบ ตอนสร้างใหม่ไม่มี', (tester) async {
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], task: _task(), onSave: (_) {}),
      );
      expect(find.text('แก้ไขงาน'), findsOneWidget);
      expect(find.bySemanticsLabel('ลบ'), findsNothing);

      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: const [],
          task: _task(),
          onSave: (_) {},
          onDelete: () {},
        ),
      );
      expect(find.bySemanticsLabel('ลบ'), findsOneWidget);
    });

    testWidgets('วันจบมาก่อนวันเริ่ม เตือนและกดบันทึกไม่ได้', (tester) async {
      var saved = 0;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: const [],
          task: _task().copyWith(
            startDate: DateTime(2026, 6, 14),
            endDate: DateTime(2026, 6, 9),
          ),
          onSave: (_) => saved++,
        ),
      );

      expect(find.text('วันจบต้องไม่มาก่อนวันเริ่ม'), findsOneWidget);

      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();
      expect(saved, 0);
    });
  });

  group('TaskCard', () {
    testWidgets('มีหมายเหตุขึ้นป้าย ไม่มีก็ไม่ขึ้น', (tester) async {
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(note: 'รอไฟล์โลโก้'),
          onTap: () {},
        ),
      );
      expect(find.text('หมายเหตุ'), findsOneWidget);

      await pumpInApp(tester, TaskCard(task: _task(), onTap: () {}));
      expect(find.text('หมายเหตุ'), findsNothing);
    });

    testWidgets('รายละเอียดยาวถูกตัดท้ายบรรทัดเดียว', (tester) async {
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(detail: 'ทำ hero section กับเมนูนำทางตาม style guide'),
          onTap: () {},
        ),
      );

      final detail = tester.widget<Text>(
        find.text('ทำ hero section กับเมนูนำทางตาม style guide'),
      );
      expect(detail.maxLines, 1);
      expect(detail.overflow, TextOverflow.ellipsis);
    });
  });

  group('โฟลว์จริงทั้งเส้น', () {
    setUp(() async {
      await getIt.reset();
      configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    });

    testWidgets('เพิ่มงานจากปุ่ม + แล้วมันโผล่ใต้กล่องเข้าทันที', (
      tester,
    ) async {
      await pumpToSpace(tester);

      expect(find.text('ยังไม่มีงาน'), findsOneWidget);

      await addTask(tester, 'จองตั๋วเครื่องบิน');

      expect(find.text('กล่องเข้า'), findsOneWidget);
      expect(find.text('จองตั๋วเครื่องบิน'), findsOneWidget);
      expect(find.text('ยังไม่มีงาน'), findsNothing);
    });

    testWidgets('โปรเจกต์เปล่าถูกซ่อน แต่โผล่พร้อมกล่องเส้นประเมื่อกรองมัน', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addProject(tester, 'สุขภาพ');

      // "ทั้งหมด": ชื่อโผล่แค่ในแถบกรอง ไม่มีหัวกลุ่มให้เกะกะ
      expect(find.text('สุขภาพ'), findsOneWidget);
      expect(find.textContaining('ยังไม่มีงานในโปรเจกต์นี้'), findsNothing);

      await tester.tap(find.text('สุขภาพ'));
      await tester.pumpAndSettle();

      expect(find.text('สุขภาพ'), findsNWidgets(2));
      expect(find.textContaining('ยังไม่มีงานในโปรเจกต์นี้'), findsOneWidget);
    });

    testWidgets('งานใหม่เกิดในโปรเจกต์ที่กรองอยู่ ไม่ตกกล่องเข้า', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addProject(tester, 'งานบ้าน');
      await tester.tap(find.text('งานบ้าน'));
      await tester.pumpAndSettle();

      await addTask(tester, 'ซ่อมก๊อกน้ำ');

      expect(find.text('ซ่อมก๊อกน้ำ'), findsOneWidget);
      expect(find.text('กล่องเข้า'), findsNothing);
    });

    testWidgets('แตะการ์ดแล้วแก้ชื่อ รายการเปลี่ยนตามทันที', (tester) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ชื่อเก่า');

      await tester.tap(find.byType(TaskCard));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ชื่อใหม่');
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pumpAndSettle();

      expect(find.text('ชื่อใหม่'), findsOneWidget);
      expect(find.text('ชื่อเก่า'), findsNothing);
    });

    testWidgets('ลบงานจากในฟอร์ม แล้วกลับไปหน้าว่าง', (tester) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ลบฉัน');

      await tester.tap(find.byType(TaskCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();

      expect(find.text('ลบฉัน'), findsNothing);
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);
    });

    testWidgets('ลบโปรเจกต์ งานของมันตกกล่องเข้า ไม่หายไปด้วย', (tester) async {
      await pumpToSpace(tester);
      await addProject(tester, 'รีแบรนด์');
      await tester.tap(find.text('รีแบรนด์'));
      await tester.pumpAndSettle();
      await addTask(tester, 'ร่างโครงเว็บใหม่');

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();

      expect(find.text('ร่างโครงเว็บใหม่'), findsOneWidget);
      expect(find.text('กล่องเข้า'), findsOneWidget);
      expect(find.text('รีแบรนด์'), findsNothing);
    });
  });
}
